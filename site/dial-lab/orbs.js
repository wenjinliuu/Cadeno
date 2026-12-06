/* ============================================================================
 * Cadeno Visual Asset Library — Bespoke Mood & Habit Orbs + SF-style Icons
 * Zero external dependencies / zero raw emoji reliance.
 * Supports 3 selectable visual families:
 *   - 'glass'   : 清透琉璃微颜 (Apple Liquid Glass marble + caustic refraction + refined soft face)
 *   - 'clay'    : 丝绒柔光潮玩 (Soft matte-satin 3D sphere + warm expressive face)
 *   - 'minimal' : 极简情绪色珠 (How We Feel / Journal inspired frosted aura bead + abstract glyph)
 * Plus 'legacy' helper strictly for side-by-side "旧版 vs 新版" audit comparison.
 * ============================================================================ */

window.CadenoOrbs = (function () {
  let _uidCounter = 0;
  const nextUid = (prefix) => `${prefix}-${(++_uidCounter).toString(36)}`;

  const MOODS = [
    {
      id: 'joy',
      name: '开心闪光',
      short: '开心',
      color: '#FFB020',
      tintSoft: 'rgba(255, 176, 32, 0.16)',
      glass: { hi: '#FFF8D6', mid: '#FFD466', deep: '#F59316', rim: '#FFEAA3', caustic: '#FFF5C2', edge: '#CC6B00', ink: '#6B3800', blush: '#FF5E3A' },
      clay:  { hi: '#FFEAB0', mid: '#FFC94D', deep: '#E8921F', bounce: '#FFE3A3', ink: '#5C3000', blush: '#FF6B4A' },
      min:   { a: '#FFE999', b: '#FFB636', c: '#FF8624', ink: '#FFFFFF' }
    },
    {
      id: 'calm',
      name: '平静舒展',
      short: '平静',
      color: '#2ED381',
      tintSoft: 'rgba(46, 211, 129, 0.16)',
      glass: { hi: '#E4FFF1', mid: '#6AEAA9', deep: '#17B96D', rim: '#BFFFE0', caustic: '#D6FFEB', edge: '#0B7D48', ink: '#0B4D2E', blush: '#FF8A7A' },
      clay:  { hi: '#C7FBE0', mid: '#5CE09B', deep: '#20B36B', bounce: '#B2F5D4', ink: '#0A472A', blush: '#FF8C7A' },
      min:   { a: '#A9F9CF', b: '#34D88A', c: '#0FA968', ink: '#FFFFFF' }
    },
    {
      id: 'neutral',
      name: '平常淡然',
      short: '平常',
      color: '#34A3FF',
      tintSoft: 'rgba(52, 163, 255, 0.16)',
      glass: { hi: '#E8F6FF', mid: '#7FCBFF', deep: '#248AF0', rim: '#C7E8FF', caustic: '#DCF2FF', edge: '#115CAD', ink: '#0D3E73', blush: '#FF91A4' },
      clay:  { hi: '#CCE9FF', mid: '#6CC0FF', deep: '#2A88E5', bounce: '#B8E0FF', ink: '#0E3B6E', blush: '#FF94A8' },
      min:   { a: '#B0E0FF', b: '#42ABFF', c: '#1E7BE0', ink: '#FFFFFF' }
    },
    {
      id: 'tired',
      name: '疲惫放空',
      short: '疲惫',
      color: '#9174FF',
      tintSoft: 'rgba(145, 116, 255, 0.16)',
      glass: { hi: '#F3EEFF', mid: '#C5B0FF', deep: '#7A59EC', rim: '#E0D4FF', caustic: '#ECE4FF', edge: '#4C2FB3', ink: '#331D70', blush: '#F48FB1' },
      clay:  { hi: '#E3D7FF', mid: '#B59BFF', deep: '#7C5CE0', bounce: '#D6C8FF', ink: '#2F1B69', blush: '#F294B4' },
      min:   { a: '#D9C9FF', b: '#9B7EFF', c: '#6C4CE0', ink: '#FFFFFF' }
    },
    {
      id: 'low',
      name: '低落委屈',
      short: '低落',
      color: '#FF667C',
      tintSoft: 'rgba(255, 102, 124, 0.16)',
      glass: { hi: '#FFECEF', mid: '#FFA4B2', deep: '#E84D67', rim: '#FFD1D9', caustic: '#FFE2E7', edge: '#A8243C', ink: '#661526', blush: '#FF5470' },
      clay:  { hi: '#FFD4DC', mid: '#FF94A5', deep: '#E0526B', bounce: '#FFC4CF', ink: '#5E1525', blush: '#FF5470' },
      min:   { a: '#FFC4CE', b: '#FF7088', c: '#E04260', ink: '#FFFFFF' }
    }
  ];

  const HABIT_CATALOG = {
    water: {
      label: '喝水',
      color: '#2FA4FF',
      hi: '#E5F7FF', mid: '#64C8FF', deep: '#0E86E0', caustic: '#D6F3FF', edge: '#0A5A9E', ink: '#084173',
      clayHi: '#C7ECFF', clayMid: '#56BFFF', clayDeep: '#1A85DC'
    },
    gym: {
      label: '健身',
      color: '#FF6F47',
      hi: '#FFF0EA', mid: '#FFA082', deep: '#E84D27', caustic: '#FFE0D4', edge: '#A82E11', ink: '#6B1D0A',
      clayHi: '#FFD9CC', clayMid: '#FF8B68', clayDeep: '#DE4E28'
    },
    tea: {
      label: '奶茶',
      color: '#F59E0B',
      hi: '#FFF6DE', mid: '#FCD06B', deep: '#D97B0C', caustic: '#FFEDC2', edge: '#965000', ink: '#5E3200',
      clayHi: '#FFE8B3', clayMid: '#F5BC47', clayDeep: '#CC760C'
    },
    read: {
      label: '阅读',
      color: '#28C97E',
      hi: '#E4FFF2', mid: '#6AE4A8', deep: '#129E5E', caustic: '#D1FFE8', edge: '#096B3E', ink: '#08472A',
      clayHi: '#C4F7DE', clayMid: '#51D696', clayDeep: '#189B5D'
    },
    meditate: {
      label: '冥想',
      color: '#8B5CF6',
      hi: '#F3EEFF', mid: '#C1A6FF', deep: '#6E42E5', caustic: '#E8DFFF', edge: '#4622A8', ink: '#2E1570',
      clayHi: '#E0D4FF', clayMid: '#AE90FA', clayDeep: '#6B42D6'
    },
    run: {
      label: '跑步',
      color: '#14B8A6',
      hi: '#E2FFFB', mid: '#5EEAD4', deep: '#0D9488', caustic: '#CCFBF1', edge: '#0A6159', ink: '#07403B',
      clayHi: '#C0F7EE', clayMid: '#45D9C4', clayDeep: '#0F8E82'
    },
    sleep: {
      label: '早睡',
      color: '#6366F1',
      hi: '#ECEEFF', mid: '#A5AEFF', deep: '#494CE0', caustic: '#DFE2FF', edge: '#2D30A3', ink: '#1E206B',
      clayHi: '#D4D8FF', clayMid: '#8C94FA', clayDeep: '#4B4ED4'
    },
    study: {
      label: '专注',
      color: '#EC4899',
      hi: '#FFECF5', mid: '#F9A0CC', deep: '#D62B80', caustic: '#FFD9EC', edge: '#961757', ink: '#610F38',
      clayHi: '#FFD4E9', clayMid: '#F285BB', clayDeep: '#CC2F7C'
    }
  };

  function getMood(id) {
    return MOODS.find(m => m.id === id) || MOODS[1];
  }

  function getHabitMeta(iconKey) {
    return HABIT_CATALOG[iconKey] || HABIT_CATALOG.water;
  }

  /* Soft, expressive, finely-proportioned faces (NO harsh thick white strokes!) */
  function refinedMoodFace(moodId, ink, blush, isClay) {
    const blushOp = isClay ? 0.44 : 0.34;
    if (moodId === 'joy') {
      return `
        <ellipse cx="26.5" cy="54.5" rx="7.2" ry="4.1" fill="${blush}" opacity="${blushOp}"/>
        <ellipse cx="73.5" cy="54.5" rx="7.2" ry="4.1" fill="${blush}" opacity="${blushOp}"/>
        <path d="M30.5 46.5 Q36.2 38.8 41.8 46.5" fill="none" stroke="${ink}" stroke-width="3.9" stroke-linecap="round"/>
        <path d="M58.2 46.5 Q63.8 38.8 69.5 46.5" fill="none" stroke="${ink}" stroke-width="3.9" stroke-linecap="round"/>
        <path d="M39.5 56 Q50 69.5 60.5 56 Q50 58.2 39.5 56 Z" fill="${ink}" opacity="0.9"/>
        <path d="M44.5 61.8 Q50 66.2 55.5 61.8 Q50 60.2 44.5 61.8 Z" fill="${blush}" opacity="0.72"/>
      `;
    }
    if (moodId === 'calm') {
      return `
        <ellipse cx="27" cy="55.5" rx="6.4" ry="3.5" fill="${blush}" opacity="${blushOp * 0.78}"/>
        <ellipse cx="73" cy="55.5" rx="6.4" ry="3.5" fill="${blush}" opacity="${blushOp * 0.78}"/>
        <ellipse cx="36.2" cy="46.2" rx="3.5" ry="4.3" fill="${ink}"/>
        <ellipse cx="63.8" cy="46.2" rx="3.5" ry="4.3" fill="${ink}"/>
        <circle cx="34.9" cy="44.3" r="1.25" fill="#ffffff" opacity="0.92"/>
        <circle cx="62.5" cy="44.3" r="1.25" fill="#ffffff" opacity="0.92"/>
        <path d="M41.2 57.5 Q50 64.8 58.8 57.5" fill="none" stroke="${ink}" stroke-width="3.5" stroke-linecap="round"/>
      `;
    }
    if (moodId === 'neutral') {
      return `
        <ellipse cx="27.5" cy="55.5" rx="5.6" ry="3.1" fill="${blush}" opacity="${blushOp * 0.62}"/>
        <ellipse cx="72.5" cy="55.5" rx="5.6" ry="3.1" fill="${blush}" opacity="${blushOp * 0.62}"/>
        <ellipse cx="36.5" cy="47.5" rx="3.3" ry="3.8" fill="${ink}"/>
        <ellipse cx="63.5" cy="47.5" rx="3.3" ry="3.8" fill="${ink}"/>
        <circle cx="35.3" cy="45.9" r="1.15" fill="#ffffff" opacity="0.9"/>
        <circle cx="62.3" cy="45.9" r="1.15" fill="#ffffff" opacity="0.9"/>
        <path d="M43 59.5 Q50 61.8 57 59.5" fill="none" stroke="${ink}" stroke-width="3.3" stroke-linecap="round"/>
      `;
    }
    if (moodId === 'tired') {
      return `
        <ellipse cx="27" cy="55.5" rx="6.2" ry="3.4" fill="${blush}" opacity="${blushOp * 0.7}"/>
        <ellipse cx="73" cy="55.5" rx="6.2" ry="3.4" fill="${blush}" opacity="${blushOp * 0.7}"/>
        <path d="M30.5 47.2 Q36.2 52.8 42 47.2" fill="none" stroke="${ink}" stroke-width="3.5" stroke-linecap="round"/>
        <path d="M58 47.2 Q63.8 52.8 69.5 47.2" fill="none" stroke="${ink}" stroke-width="3.5" stroke-linecap="round"/>
        <ellipse cx="50" cy="60.8" rx="4.0" ry="3.1" fill="${ink}" opacity="0.78"/>
        <ellipse cx="50" cy="60.4" rx="1.8" ry="1.2" fill="#ffffff" opacity="0.24"/>
      `;
    }
    // low (empathetic wistful pout, never harsh/angry)
    return `
      <ellipse cx="27.5" cy="56" rx="6.0" ry="3.3" fill="${blush}" opacity="${blushOp * 0.75}"/>
      <ellipse cx="72.5" cy="56" rx="6.0" ry="3.3" fill="${blush}" opacity="${blushOp * 0.75}"/>
      <path d="M30.5 39.2 Q35.8 38.2 40.5 35.8" fill="none" stroke="${ink}" stroke-width="2.6" stroke-linecap="round" opacity="0.7"/>
      <path d="M69.5 39.2 Q64.2 38.2 59.5 35.8" fill="none" stroke="${ink}" stroke-width="2.6" stroke-linecap="round" opacity="0.7"/>
      <ellipse cx="36.5" cy="48.5" rx="3.6" ry="4.1" fill="${ink}"/>
      <ellipse cx="63.5" cy="48.5" rx="3.6" ry="4.1" fill="${ink}"/>
      <circle cx="35.1" cy="46.7" r="1.35" fill="#ffffff" opacity="0.95"/>
      <circle cx="62.1" cy="46.7" r="1.35" fill="#ffffff" opacity="0.95"/>
      <circle cx="37.8" cy="50.1" r="0.7" fill="#ffffff" opacity="0.75"/>
      <circle cx="64.8" cy="50.1" r="0.7" fill="#ffffff" opacity="0.75"/>
      <path d="M42.8 62.6 Q50 56.8 57.2 62.6" fill="none" stroke="${ink}" stroke-width="3.3" stroke-linecap="round"/>
    `;
  }

  /* Minimal adult abstract mood glyphs (Style 3: 'minimal' — How We Feel inspired) */
  function minimalMoodGlyph(moodId, stroke) {
    if (moodId === 'joy') {
      return `
        <path d="M50 28 C51.8 41.2 58.8 48.2 72 50 C58.8 51.8 51.8 58.8 50 72 C48.2 58.8 41.2 51.8 28 50 C41.2 48.2 48.2 41.2 50 28 Z" fill="${stroke}" opacity="0.92"/>
      `;
    }
    if (moodId === 'calm') {
      return `
        <path d="M27 45 Q38.5 36 50 45 T73 45" fill="none" stroke="${stroke}" stroke-width="4.2" stroke-linecap="round" opacity="0.92"/>
        <path d="M31 58 Q40.5 51 50 58 T69 58" fill="none" stroke="${stroke}" stroke-width="4.0" stroke-linecap="round" opacity="0.7"/>
      `;
    }
    if (moodId === 'neutral') {
      return `
        <circle cx="50" cy="50" r="16" fill="none" stroke="${stroke}" stroke-width="4.2" opacity="0.86"/>
        <circle cx="50" cy="50" r="4.5" fill="${stroke}" opacity="0.95"/>
      `;
    }
    if (moodId === 'tired') {
      return `
        <path d="M60 33 A19 19 0 1 0 66 61 A14.5 14.5 0 1 1 60 33 Z" fill="${stroke}" opacity="0.9"/>
      `;
    }
    return `
      <path d="M50 29 C50 29 34 47 34 57.5 A16 16 0 0 0 66 57.5 C66 47 50 29 50 29 Z" fill="none" stroke="${stroke}" stroke-width="4.2" stroke-linejoin="round" opacity="0.92"/>
      <path d="M42.5 56.5 A7.5 7.5 0 0 0 49.5 64" fill="none" stroke="${stroke}" stroke-width="3.2" stroke-linecap="round" opacity="0.65"/>
    `;
  }

  /* Render redesigned Mood Orb in chosen style ('glass' | 'clay' | 'minimal' | 'legacy') */
  function moodOrbSVG(moodId, size = 34, style = 'glass') {
    const m = getMood(moodId);
    const uid = nextUid(`mo-${moodId}`);

    if (style === 'legacy') {
      // Strictly for Before/After comparison card
      const legacyFaces = {
        joy: `<path d="M24 44 Q32 32 40 44 M60 44 Q68 32 76 44 M28 58 Q50 84 72 58" fill="none" stroke="#fff" stroke-width="7.5" stroke-linecap="round"/>`,
        calm: `<circle cx="33" cy="43" r="4.8" fill="#fff"/><circle cx="67" cy="43" r="4.8" fill="#fff"/><path d="M33 60 Q50 76 67 60" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"/>`,
        neutral: `<circle cx="33" cy="43" r="4.8" fill="#fff"/><circle cx="67" cy="43" r="4.8" fill="#fff"/><path d="M36 65 Q50 69 64 65" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"/>`,
        tired: `<path d="M25 44 Q33 52 41 44 M59 44 Q67 52 75 44" fill="none" stroke="#fff" stroke-width="7" stroke-linecap="round"/><ellipse cx="50" cy="67" rx="7" ry="5.5" fill="none" stroke="#fff" stroke-width="6.5"/>`,
        low: `<circle cx="33" cy="46" r="4.6" fill="#fff"/><circle cx="67" cy="46" r="4.6" fill="#fff"/><path d="M25 34 L40 29 M75 34 L60 29 M33 72 Q50 58 67 72" fill="none" stroke="#fff" stroke-width="6.8" stroke-linecap="round"/>`
      };
      return `<svg width="${size}" height="${size}" viewBox="0 0 100 100" style="flex-shrink:0;display:block;">
        <defs><radialGradient id="${uid}" cx="34%" cy="28%" r="72%"><stop offset="0%" stop-color="${m.glass.mid}"/><stop offset="100%" stop-color="${m.glass.deep}"/></radialGradient></defs>
        <circle cx="50" cy="50" r="46" fill="url(#${uid})"/>
        ${legacyFaces[moodId] || legacyFaces.calm}
      </svg>`;
    }

    if (style === 'clay') {
      const c = m.clay;
      return `<svg width="${size}" height="${size}" viewBox="0 0 100 100" style="flex-shrink:0;display:block;overflow:visible;">
        <defs>
          <radialGradient id="${uid}-b" cx="38%" cy="26%" r="74%">
            <stop offset="0%" stop-color="${c.hi}"/>
            <stop offset="48%" stop-color="${c.mid}"/>
            <stop offset="100%" stop-color="${c.deep}"/>
          </radialGradient>
          <radialGradient id="${uid}-bo" cx="50%" cy="88%" r="48%">
            <stop offset="0%" stop-color="${c.bounce}" stop-opacity="0.55"/>
            <stop offset="100%" stop-color="${c.bounce}" stop-opacity="0"/>
          </radialGradient>
        </defs>
        <circle cx="50" cy="52" r="45" fill="${c.deep}" opacity="0.22"/>
        <circle cx="50" cy="50" r="46" fill="url(#${uid}-b)"/>
        <circle cx="50" cy="50" r="46" fill="url(#${uid}-bo)"/>
        <ellipse cx="38" cy="24" rx="19" ry="10" transform="rotate(-14 38 24)" fill="#ffffff" opacity="0.32"/>
        <circle cx="50" cy="50" r="45.2" fill="none" stroke="rgba(255,255,255,0.45)" stroke-width="1.4"/>
        ${refinedMoodFace(moodId, c.ink, c.blush, true)}
      </svg>`;
    }

    if (style === 'minimal') {
      const n = m.min;
      return `<svg width="${size}" height="${size}" viewBox="0 0 100 100" style="flex-shrink:0;display:block;overflow:visible;">
        <defs>
          <linearGradient id="${uid}-g" x1="18%" y1="10%" x2="82%" y2="92%">
            <stop offset="0%" stop-color="${n.a}"/>
            <stop offset="48%" stop-color="${n.b}"/>
            <stop offset="100%" stop-color="${n.c}"/>
          </linearGradient>
          <radialGradient id="${uid}-s" cx="32%" cy="22%" r="54%">
            <stop offset="0%" stop-color="#ffffff" stop-opacity="0.58"/>
            <stop offset="100%" stop-color="#ffffff" stop-opacity="0"/>
          </radialGradient>
          <linearGradient id="${uid}-r" x1="15%" y1="5%" x2="85%" y2="95%">
            <stop offset="0%" stop-color="#ffffff" stop-opacity="0.88"/>
            <stop offset="50%" stop-color="#ffffff" stop-opacity="0.12"/>
            <stop offset="100%" stop-color="#ffffff" stop-opacity="0.45"/>
          </linearGradient>
        </defs>
        <circle cx="50" cy="52.5" r="44" fill="${n.c}" opacity="0.24"/>
        <circle cx="50" cy="50" r="46" fill="url(#${uid}-g)"/>
        <circle cx="50" cy="50" r="46" fill="url(#${uid}-s)"/>
        <path d="M22 36 A36 36 0 0 1 60 15" fill="none" stroke="#ffffff" stroke-width="2.4" stroke-linecap="round" opacity="0.55"/>
        ${minimalMoodGlyph(moodId, n.ink)}
        <circle cx="50" cy="50" r="45.2" fill="none" stroke="url(#${uid}-r)" stroke-width="1.8"/>
      </svg>`;
    }

    // Default: 'glass' — 清透琉璃微颜 (multi-layer optical glass marble + bottom caustic glow + soft embedded face)
    const g = m.glass;
    return `<svg width="${size}" height="${size}" viewBox="0 0 100 100" style="flex-shrink:0;display:block;overflow:visible;">
      <defs>
        <radialGradient id="${uid}-body" cx="35%" cy="24%" r="74%">
          <stop offset="0%" stop-color="${g.hi}"/>
          <stop offset="42%" stop-color="${g.mid}"/>
          <stop offset="86%" stop-color="${g.deep}"/>
          <stop offset="100%" stop-color="${g.edge}"/>
        </radialGradient>
        <radialGradient id="${uid}-caustic" cx="54%" cy="80%" r="42%">
          <stop offset="0%" stop-color="${g.caustic}" stop-opacity="0.88"/>
          <stop offset="58%" stop-color="${g.mid}" stop-opacity="0.22"/>
          <stop offset="100%" stop-color="${g.deep}" stop-opacity="0"/>
        </radialGradient>
        <linearGradient id="${uid}-rim" x1="14%" y1="6%" x2="86%" y2="94%">
          <stop offset="0%" stop-color="#ffffff" stop-opacity="0.92"/>
          <stop offset="45%" stop-color="#ffffff" stop-opacity="0.16"/>
          <stop offset="100%" stop-color="${g.rim}" stop-opacity="0.72"/>
        </linearGradient>
        <linearGradient id="${uid}-sheen" x1="25%" y1="0%" x2="72%" y2="62%">
          <stop offset="0%" stop-color="#ffffff" stop-opacity="0.72"/>
          <stop offset="55%" stop-color="#ffffff" stop-opacity="0.08"/>
          <stop offset="100%" stop-color="#ffffff" stop-opacity="0"/>
        </linearGradient>
      </defs>
      <circle cx="50" cy="53" r="43.5" fill="${g.deep}" opacity="0.22"/>
      <circle cx="50" cy="50" r="46.2" fill="url(#${uid}-body)"/>
      <circle cx="50" cy="50" r="46.2" fill="url(#${uid}-caustic)"/>
      <ellipse cx="52" cy="79" rx="22" ry="9.5" fill="#ffffff" opacity="0.28"/>
      <g opacity="0.92">
        ${refinedMoodFace(moodId, g.ink, g.blush, false)}
      </g>
      <ellipse cx="47" cy="27" rx="31" ry="18" fill="url(#${uid}-sheen)"/>
      <ellipse cx="33.5" cy="23.5" rx="10.5" ry="5.0" transform="rotate(-29 33.5 23.5)" fill="#ffffff" opacity="0.84"/>
      <circle cx="23.5" cy="34" r="2.3" fill="#ffffff" opacity="0.72"/>
      <circle cx="50" cy="50" r="45.2" fill="none" stroke="url(#${uid}-rim)" stroke-width="2.0"/>
    </svg>`;
  }

  /* Crisp SF-Symbol-inspired monochrome vector glyphs (viewBox 0 0 100 100 centered) */
  function habitGlyphPath(iconKey, color, strokeW = 4.6) {
    switch (iconKey) {
      case 'water':
        return `
          <path d="M50 26 C50 26 32.5 46 32.5 58 A17.5 17.5 0 0 0 67.5 58 C67.5 46 50 26 50 26 Z" fill="${color}" opacity="0.92"/>
          <path d="M41.5 57.5 A8.8 8.8 0 0 0 49.5 66" fill="none" stroke="#ffffff" stroke-width="3.6" stroke-linecap="round" opacity="0.72"/>
        `;
      case 'gym':
        return `
          <line x1="33" y1="50" x2="67" y2="50" stroke="${color}" stroke-width="5.2" stroke-linecap="round"/>
          <rect x="27" y="36" width="8.5" height="28" rx="4.2" fill="${color}"/>
          <rect x="64.5" y="36" width="8.5" height="28" rx="4.2" fill="${color}"/>
          <rect x="19" y="42" width="6.5" height="16" rx="3.2" fill="${color}" opacity="0.85"/>
          <rect x="74.5" y="42" width="6.5" height="16" rx="3.2" fill="${color}" opacity="0.85"/>
        `;
      case 'tea':
        return `
          <line x1="56" y1="24" x2="51.5" y2="38" stroke="${color}" stroke-width="4.4" stroke-linecap="round"/>
          <line x1="31" y1="38" x2="69" y2="38" stroke="${color}" stroke-width="4.8" stroke-linecap="round"/>
          <path d="M34.5 38 L39 68.5 A4.5 4.5 0 0 0 43.4 72.5 H56.6 A4.5 4.5 0 0 0 61 68.5 L65.5 38 Z" fill="none" stroke="${color}" stroke-width="4.2" stroke-linejoin="round"/>
          <circle cx="45.5" cy="64" r="2.8" fill="${color}"/>
          <circle cx="53.5" cy="65" r="2.8" fill="${color}"/>
          <circle cx="50" cy="58.5" r="2.4" fill="${color}" opacity="0.8"/>
        `;
      case 'read':
        return `
          <path d="M50 36 C44 31.5 34 30.5 27 33.5 V65.5 C34 62.5 44 63.5 50 68 C56 63.5 66 62.5 73 65.5 V33.5 C66 30.5 56 31.5 50 36 Z" fill="none" stroke="${color}" stroke-width="4.2" stroke-linejoin="round"/>
          <line x1="50" y1="36" x2="50" y2="67.5" stroke="${color}" stroke-width="3.6" stroke-linecap="round"/>
        `;
      case 'meditate':
        return `
          <path d="M50 26 C52 40.5 59.5 48 74 50 C59.5 52 52 59.5 50 74 C48 59.5 40.5 52 26 50 C40.5 48 48 40.5 50 26 Z" fill="${color}" opacity="0.92"/>
          <circle cx="67.5" cy="32.5" r="3.2" fill="${color}" opacity="0.72"/>
        `;
      case 'run':
        return `
          <path d="M53.5 26 C53.5 26 37 40 37 54.5 C37 64 43 72 52 72 C61.5 72 67 64.5 67 55.5 C67 48.5 63.5 43.5 59 40 C59 45 55.5 47.5 53 47 C57 40.5 56 31 53.5 26 Z" fill="${color}" opacity="0.92"/>
        `;
      case 'sleep':
        return `
          <path d="M58 30 A20 20 0 1 0 70 59.5 A15.5 15.5 0 1 1 58 30 Z" fill="${color}" opacity="0.92"/>
          <circle cx="66" cy="36" r="2.8" fill="${color}" opacity="0.8"/>
        `;
      case 'study':
      default:
        return `
          <circle cx="50" cy="52" r="19" fill="none" stroke="${color}" stroke-width="4.4"/>
          <line x1="44" y1="27" x2="56" y2="27" stroke="${color}" stroke-width="4.4" stroke-linecap="round"/>
          <path d="M50 42 V52 L57 56" fill="none" stroke="${color}" stroke-width="4.2" stroke-linecap="round" stroke-linejoin="round"/>
        `;
    }
  }

  /* Render redesigned Habit Glass Ball in matching orb style */
  function habitOrbSVG(iconKey, size = 34, style = 'glass') {
    const h = getHabitMeta(iconKey);
    const uid = nextUid(`ho-${iconKey}`);

    if (style === 'clay') {
      return `<svg width="${size}" height="${size}" viewBox="0 0 100 100" style="flex-shrink:0;display:block;overflow:visible;">
        <defs>
          <radialGradient id="${uid}-b" cx="36%" cy="24%" r="74%">
            <stop offset="0%" stop-color="${h.clayHi}"/>
            <stop offset="52%" stop-color="${h.clayMid}"/>
            <stop offset="100%" stop-color="${h.clayDeep}"/>
          </radialGradient>
        </defs>
        <circle cx="50" cy="52" r="44.5" fill="${h.clayDeep}" opacity="0.22"/>
        <circle cx="50" cy="50" r="46" fill="url(#${uid}-b)"/>
        <ellipse cx="38" cy="23" rx="18" ry="9" transform="rotate(-14 38 23)" fill="#ffffff" opacity="0.34"/>
        <circle cx="50" cy="50" r="45.2" fill="none" stroke="rgba(255,255,255,0.48)" stroke-width="1.4"/>
        <g transform="translate(0, 1.5)" opacity="0.94">
          ${habitGlyphPath(iconKey, '#ffffff')}
        </g>
      </svg>`;
    }

    if (style === 'minimal') {
      return `<svg width="${size}" height="${size}" viewBox="0 0 100 100" style="flex-shrink:0;display:block;overflow:visible;">
        <defs>
          <linearGradient id="${uid}-g" x1="18%" y1="10%" x2="82%" y2="90%">
            <stop offset="0%" stop-color="${h.hi}"/>
            <stop offset="100%" stop-color="${h.mid}" stop-opacity="0.45"/>
          </linearGradient>
        </defs>
        <circle cx="50" cy="50" r="45.5" fill="url(#${uid}-g)" stroke="${h.color}" stroke-opacity="0.34" stroke-width="2.2"/>
        ${habitGlyphPath(iconKey, h.deep)}
      </svg>`;
    }

    // Default: 'glass' — optical translucent crystal sphere matching lottery-ios + mood marbles!
    return `<svg width="${size}" height="${size}" viewBox="0 0 100 100" style="flex-shrink:0;display:block;overflow:visible;">
      <defs>
        <radialGradient id="${uid}-body" cx="34%" cy="22%" r="76%">
          <stop offset="0%" stop-color="${h.hi}"/>
          <stop offset="44%" stop-color="${h.mid}"/>
          <stop offset="86%" stop-color="${h.deep}"/>
          <stop offset="100%" stop-color="${h.edge}"/>
        </radialGradient>
        <radialGradient id="${uid}-caustic" cx="55%" cy="82%" r="42%">
          <stop offset="0%" stop-color="${h.caustic}" stop-opacity="0.82"/>
          <stop offset="100%" stop-color="${h.deep}" stop-opacity="0"/>
        </radialGradient>
        <linearGradient id="${uid}-rim" x1="12%" y1="6%" x2="88%" y2="94%">
          <stop offset="0%" stop-color="#ffffff" stop-opacity="0.92"/>
          <stop offset="48%" stop-color="#ffffff" stop-opacity="0.14"/>
          <stop offset="100%" stop-color="${h.hi}" stop-opacity="0.72"/>
        </linearGradient>
        <linearGradient id="${uid}-sheen" x1="25%" y1="0%" x2="72%" y2="58%">
          <stop offset="0%" stop-color="#ffffff" stop-opacity="0.68"/>
          <stop offset="100%" stop-color="#ffffff" stop-opacity="0"/>
        </linearGradient>
      </defs>
      <circle cx="50" cy="53" r="43.5" fill="${h.deep}" opacity="0.22"/>
      <circle cx="50" cy="50" r="46.2" fill="url(#${uid}-body)"/>
      <circle cx="50" cy="50" r="46.2" fill="url(#${uid}-caustic)"/>
      <g opacity="0.95" transform="translate(0, 1.5)">
        ${habitGlyphPath(iconKey, '#ffffff')}
      </g>
      <ellipse cx="47" cy="25" rx="30" ry="16" fill="url(#${uid}-sheen)"/>
      <ellipse cx="33" cy="22.5" rx="10" ry="4.6" transform="rotate(-29 33 22.5)" fill="#ffffff" opacity="0.82"/>
      <circle cx="23.5" cy="33" r="2.2" fill="#ffffff" opacity="0.7"/>
      <circle cx="50" cy="50" r="45.2" fill="none" stroke="url(#${uid}-rim)" stroke-width="2.0"/>
    </svg>`;
  }

  /* Crisp UI SF-Symbol-style stroke icons for tabs, buttons, headers, corners */
  function uiIcon(name, size = 16, stroke = 'currentColor', sw = 1.9) {
    const p = {
      sun: `<circle cx="12" cy="12" r="4.2"/><path d="M12 2.8v2.2M12 19v2.2M4.9 4.9l1.6 1.6M17.5 17.5l1.6 1.6M2.8 12H5M19 12h2.2M4.9 19.1l1.6-1.6M17.5 6.5l1.6-1.6"/>`,
      calendar: `<rect x="3.5" y="5" width="17" height="15.5" rx="3.2"/><path d="M3.5 9.8h17M8 3v3.5M16 3v3.5"/>`,
      jar: `<path d="M8.5 3.5h7M7.2 6.8h9.6a2.2 2.2 0 0 1 2.2 2.2v8.2a3.8 3.8 0 0 1-3.8 3.8H8.8A3.8 3.8 0 0 1 5 17.2V9a2.2 2.2 0 0 1 2.2-2.2z"/><circle cx="10" cy="15.2" r="1.4" fill="${stroke}" stroke="none"/><circle cx="14.2" cy="15.6" r="1.5" fill="${stroke}" stroke="none"/><circle cx="12.2" cy="12.4" r="1.2" fill="${stroke}" stroke="none"/>`,
      insights: `<path d="M4 16.5l4.6-5.2 3.8 3.2L19.5 7"/><circle cx="19.5" cy="7" r="1.6" fill="${stroke}" stroke="none"/><path d="M4 20h16" opacity="0.45"/>`,
      settings: `<circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 1 1-2.83 2.83l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 1 1-4 0v-.09a1.65 1.65 0 0 0-1-1.51 1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 1 1-2.83-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 1 1 0-4h.09a1.65 1.65 0 0 0 1.51-1 1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 1 1 2.83-2.83l.06.06a1.65 1.65 0 0 0 1.82.33h.01a1.65 1.65 0 0 0 1-1.51V3a2 2 0 1 1 4 0v.09a1.65 1.65 0 0 0 1 1.51h.01a1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 1 1 2.83 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82v.01a1.65 1.65 0 0 0 1.51 1H21a2 2 0 1 1 0 4h-.09a1.65 1.65 0 0 0-1.51 1z"/>`,
      bell: `<path d="M18 8.5a6 6 0 1 0-12 0c0 6-2.5 7.5-2.5 7.5h17S18 14.5 18 8.5z"/><path d="M10.2 19a2 2 0 0 0 3.6 0"/>`,
      bolt: `<path d="M13 2.8L5.5 13.2h5.8L10.6 21.2 18.5 10.8h-5.8L13 2.8z" fill="${stroke}" stroke="none"/>`,
      repeat: `<path d="M17 2.8l3.2 3.2L17 9.2"/><path d="M3.8 11.2V9.5A3.5 3.5 0 0 1 7.3 6h12.9"/><path d="M7 21.2l-3.2-3.2L7 14.8"/><path d="M20.2 12.8v1.7A3.5 3.5 0 0 1 16.7 18H3.8"/>`,
      timer: `<circle cx="12" cy="13" r="7.5"/><path d="M9.5 3h5M12 9.2V13l2.6 1.8"/>`,
      rings: `<circle cx="12" cy="12" r="8.5"/><circle cx="12" cy="12" r="5.2"/><circle cx="12" cy="12" r="2"/>`,
      layers: `<path d="M12 3.8L3.5 8.5 12 13.2 20.5 8.5 12 3.8z"/><path d="M3.5 12.5L12 17.2 20.5 12.5"/><path d="M3.5 16.3L12 21 20.5 16.3"/>`,
      share: `<path d="M12 15.5V4M7.8 8.2L12 4l4.2 4.2"/><path d="M5 12.8v5.4A1.8 1.8 0 0 0 6.8 20h10.4a1.8 1.8 0 0 0 1.8-1.8v-5.4"/>`,
      plus: `<path d="M12 5v14M5 12h14"/>`,
      list: `<path d="M4.5 7h15M4.5 12h15M4.5 17h10"/>`,
      sparkle: `<path d="M12 3c.8 4.8 4.2 8.2 9 9-4.8.8-8.2 4.2-9 9-.8-4.8-4.2-8.2-9-9 4.8-.8 8.2-4.2 9-9z" fill="${stroke}" stroke="none"/>`,
      shake: `<path d="M5.5 8.5a7 7 0 0 1 0 7M18.5 8.5a7 7 0 0 0 0 7M8.8 10.2a3.5 3.5 0 0 1 0 3.6M15.2 10.2a3.5 3.5 0 0 0 0 3.6"/><circle cx="12" cy="12" r="1.4" fill="${stroke}" stroke="none"/>`,
      chevronR: `<path d="M9 6l6 6-6 6"/>`,
      chevronL: `<path d="M15 6l-6 6 6 6"/>`,
      chevronD: `<path d="M6.5 9.5l5.5 5.5 5.5-5.5"/>`,
      palette: `<path d="M12 3.2a8.8 8.8 0 0 0 0 17.6 1.8 1.8 0 0 0 1.3-3 1.7 1.7 0 0 1 1.3-2.8h1.8A4.6 4.6 0 0 0 21 10.4C21 6.3 16.9 3.2 12 3.2z"/><circle cx="7.8" cy="11.5" r="1.2" fill="${stroke}" stroke="none"/><circle cx="10.4" cy="7.8" r="1.2" fill="${stroke}" stroke="none"/><circle cx="14.8" cy="7.8" r="1.2" fill="${stroke}" stroke="none"/>`,
      grid: `<rect x="4" y="4" width="6.5" height="6.5" rx="1.8"/><rect x="13.5" y="4" width="6.5" height="6.5" rx="1.8"/><rect x="4" y="13.5" width="6.5" height="6.5" rx="1.8"/><rect x="13.5" y="13.5" width="6.5" height="6.5" rx="1.8"/>`,
      cloud: `<path d="M7 18h10.5a3.5 3.5 0 0 0 .5-6.96A5.2 5.2 0 0 0 8 9.2 3.8 3.8 0 0 0 7 18z"/>`,
      check: `<path d="M5 12.5l4.4 4.5L19 7.5"/>`
    };
    return `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="${stroke}" stroke-width="${sw}" stroke-linecap="round" stroke-linejoin="round" style="display:block;flex-shrink:0;">${p[name] || ''}</svg>`;
  }

  return {
    MOODS,
    HABIT_CATALOG,
    getMood,
    getHabitMeta,
    moodOrbSVG,
    habitOrbSVG,
    uiIcon
  };
})();
