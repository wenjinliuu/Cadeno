/* ============================================================================
 * Cadeno Accumulate Glass Jar — Lightweight 2D Gravity & Dynamic-Radius Physics
 * Mirrors lottery-ios optical glass jar dynamic ball scaling:
 *   r = clamp(sqrt((W * H * fill) / (N * pi)), minR, maxR)
 * Renders ultra-crisp retina SVG glass marbles positioned via GPU translate3d.
 * ============================================================================ */

window.CadenoJarPhysics = (function () {
  class JarSim {
    constructor(containerEl) {
      this.el = containerEl;
      this.balls = [];
      this.w = 320;
      this.h = 228;
      this.raf = null;
      this.lastTs = 0;
      this.sleepFrames = 0;
      this.cornerR = 28;
    }

    computeRadius(count) {
      const n = Math.max(1, count);
      const area = this.w * this.h * 0.49;
      const r = Math.sqrt(area / (n * Math.PI));
      return Math.max(12, Math.min(26, r));
    }

    sync(items, orbStyle, opts = {}) {
      if (!this.el) return;
      const rect = this.el.getBoundingClientRect();
      this.w = rect.width > 60 ? rect.width : 316;
      this.h = rect.height > 60 ? rect.height : 226;

      const r = this.computeRadius(items.length);
      const prevMap = new Map(this.balls.map(b => [b.id, b]));
      const dropFresh = !!opts.dropFresh;
      const keepIds = new Set(items.map(it => it.id));

      // Remove stale DOM nodes
      this.balls.forEach(b => {
        if (!keepIds.has(b.id) && b.node && b.node.parentNode) {
          b.node.parentNode.removeChild(b.node);
        }
      });

      const nextBalls = [];
      items.forEach((it, idx) => {
        const old = prevMap.get(it.id);
        const needNewSvg = !old || old.style !== orbStyle || Math.abs(old.r - r) > 0.8 || old.kind !== it.kind || old.key !== it.key;
        let node = old ? old.node : null;
        if (!node) {
          node = document.createElement('div');
          node.className = 'jar-ball-node';
          node.title = it.label || '';
          node.addEventListener('pointerdown', (ev) => {
            ev.stopPropagation();
            const target = this.balls.find(x => x.id === it.id);
            if (target) {
              target.vy = -210 - Math.random() * 90;
              target.vx = (Math.random() - 0.5) * 180;
              target.vr = (Math.random() - 0.5) * 160;
              this.wake();
            }
            if (typeof opts.onTapBall === 'function') opts.onTapBall(it);
          });
          this.el.appendChild(node);
        }
        const diam = Math.round(r * 2);
        if (needNewSvg) {
          node.style.width = `${diam}px`;
          node.style.height = `${diam}px`;
          node.innerHTML = it.kind === 'mood'
            ? window.CadenoOrbs.moodOrbSVG(it.key, diam, orbStyle)
            : window.CadenoOrbs.habitOrbSVG(it.key, diam, orbStyle);
        }

        if (old && !dropFresh) {
          old.r = r;
          old.style = orbStyle;
          old.x = Math.max(r + 4, Math.min(this.w - r - 4, old.x));
          old.y = Math.min(this.h - r - 4, old.y);
          nextBalls.push(old);
        } else if (it.isNew) {
          // Drop smoothly from upper neck of the glass jar
          nextBalls.push({
            id: it.id, kind: it.kind, key: it.key, label: it.label, style: orbStyle, node,
            r,
            x: this.w * (0.28 + Math.random() * 0.44),
            y: r + 4,
            vx: (Math.random() - 0.5) * 75,
            vy: 60,
            angle: (Math.random() - 0.5) * 18,
            vr: (Math.random() - 0.5) * 90
          });
          delete it.isNew;
        } else {
          // Seed neatly in settled lower rows with slight organic jitter
          const cols = Math.max(3, Math.floor((this.w - 16) / (r * 2.02)));
          const row = Math.floor(idx / cols);
          const col = idx % cols;
          const jitter = ((idx * 37) % 11) - 5;
          const baseX = 10 + r + col * ((this.w - 20 - r * 2) / Math.max(1, cols - 1)) + jitter * 0.45;
          const baseY = dropFresh
            ? Math.max(r + 6, this.h - r - 8 - row * r * 2.15 - 38 - (idx % 4) * 14)
            : Math.max(r + 6, this.h - r - 6 - row * r * 1.88);
          nextBalls.push({
            id: it.id, kind: it.kind, key: it.key, label: it.label, style: orbStyle, node,
            r,
            x: Math.max(r + 5, Math.min(this.w - r - 5, baseX)),
            y: baseY,
            vx: (Math.random() - 0.5) * (dropFresh ? 40 : 12),
            vy: dropFresh ? 20 + (idx % 3) * 18 : 0,
            angle: ((idx * 19) % 21) - 10,
            vr: (Math.random() - 0.5) * 20
          });
        }
      });

      this.balls = nextBalls;
      // Pre-settle a few iterations immediately so initial frame never looks overlapping!
      if (!dropFresh) {
        for (let k = 0; k < 22; k++) this.stepPhysics(0.016, true);
      }
      this.paint();
      this.wake();
    }

    shake() {
      this.balls.forEach(b => {
        b.vy -= 210 + Math.random() * 190;
        b.vx += (Math.random() - 0.5) * 280;
        b.vr += (Math.random() - 0.5) * 190;
      });
      this.wake();
    }

    wake() {
      this.sleepFrames = 0;
      if (!this.raf) {
        this.lastTs = 0;
        this.raf = requestAnimationFrame((ts) => this.loop(ts));
      }
    }

    stop() {
      if (this.raf) cancelAnimationFrame(this.raf);
      this.raf = null;
    }

    stepPhysics(dt, quiet = false) {
      const g = 740;
      const damp = quiet ? 0.72 : 0.986;
      const wallPad = 5;
      const floorY = this.h - wallPad;
      const ceilY = wallPad;
      const n = this.balls.length;
      let totalEnergy = 0;

      for (let i = 0; i < n; i++) {
        const b = this.balls[i];
        b.vy += g * dt;
        b.vx *= damp;
        b.vy *= damp;
        b.x += b.vx * dt;
        b.y += b.vy * dt;
        // Gentle upright self-righting torque so faces stay charmingly readable!
        b.vr += (-b.angle * 9.5) * dt;
        b.vr *= 0.90;
        b.angle += b.vr * dt;
        b.angle = Math.max(-28, Math.min(28, b.angle));

        if (b.x - b.r < wallPad) {
          b.x = wallPad + b.r;
          b.vx = Math.abs(b.vx) * 0.42;
        } else if (b.x + b.r > this.w - wallPad) {
          b.x = this.w - wallPad - b.r;
          b.vx = -Math.abs(b.vx) * 0.42;
        }
        if (b.y + b.r > floorY) {
          b.y = floorY - b.r;
          b.vy = -Math.abs(b.vy) * (quiet ? 0.1 : 0.34);
          b.vx *= 0.88;
        } else if (b.y - b.r < ceilY) {
          b.y = ceilY + b.r;
          b.vy = Math.abs(b.vy) * 0.25;
        }

        // Rounded bottom corners of the native glass jar
        const cr = this.cornerR;
        if (b.y > this.h - cr) {
          if (b.x < cr) {
            const dx = b.x - cr, dy = b.y - (this.h - cr);
            const dist = Math.hypot(dx, dy) || 0.001;
            const maxD = cr - wallPad - b.r;
            if (maxD > 0 && dist > maxD) {
              b.x = cr + (dx / dist) * maxD;
              b.y = (this.h - cr) + (dy / dist) * maxD;
              b.vx *= 0.6; b.vy *= 0.6;
            }
          } else if (b.x > this.w - cr) {
            const dx = b.x - (this.w - cr), dy = b.y - (this.h - cr);
            const dist = Math.hypot(dx, dy) || 0.001;
            const maxD = cr - wallPad - b.r;
            if (maxD > 0 && dist > maxD) {
              b.x = (this.w - cr) + (dx / dist) * maxD;
              b.y = (this.h - cr) + (dy / dist) * maxD;
              b.vx *= 0.6; b.vy *= 0.6;
            }
          }
        }
      }

      // Circle-circle overlap resolution (3 solver passes)
      for (let pass = 0; pass < 3; pass++) {
        for (let i = 0; i < n; i++) {
          const a = this.balls[i];
          for (let j = i + 1; j < n; j++) {
            const b = this.balls[j];
            const dx = b.x - a.x;
            const dy = b.y - a.y;
            const minD = a.r + b.r + 0.6;
            const d2 = dx * dx + dy * dy;
            if (d2 < minD * minD) {
              const d = Math.sqrt(d2) || 0.001;
              const nx = dx / d, ny = dy / d;
              const overlap = (minD - d) * 0.5;
              a.x -= nx * overlap;
              a.y -= ny * overlap;
              b.x += nx * overlap;
              b.y += ny * overlap;
              if (pass === 0 && !quiet) {
                const rvx = b.vx - a.vx, rvy = b.vy - a.vy;
                const velAlong = rvx * nx + rvy * ny;
                if (velAlong < 0) {
                  const imp = -velAlong * 0.62;
                  a.vx -= imp * nx; a.vy -= imp * ny;
                  b.vx += imp * nx; b.vy += imp * ny;
                }
              }
            }
          }
        }
      }

      for (let i = 0; i < n; i++) {
        const b = this.balls[i];
        totalEnergy += Math.abs(b.vx) + Math.abs(b.vy) + Math.abs(b.vr) * 0.2;
      }
      return totalEnergy / Math.max(1, n);
    }

    paint() {
      for (let i = 0; i < this.balls.length; i++) {
        const b = this.balls[i];
        const lx = b.x - b.r;
        const ly = b.y - b.r;
        b.node.style.transform = `translate3d(${lx.toFixed(1)}px, ${ly.toFixed(1)}px, 0) rotate(${b.angle.toFixed(1)}deg)`;
      }
    }

    loop(ts) {
      if (!this.el || !document.body.contains(this.el)) {
        this.raf = null;
        return;
      }
      const dt = this.lastTs ? Math.min(0.025, (ts - this.lastTs) / 1000) : 0.016;
      this.lastTs = ts;
      const avgE = this.stepPhysics(dt, false);
      this.paint();
      if (avgE < 3.2) {
        this.sleepFrames++;
        if (this.sleepFrames > 28) {
          this.raf = null;
          return;
        }
      } else {
        this.sleepFrames = 0;
      }
      this.raf = requestAnimationFrame((t) => this.loop(t));
    }
  }

  return { JarSim };
})();
