/* ============================================================================
 * 日律 · Cadeno — Full 5-Tab Interactive App Design Audit Studio (v2)
 * Shared reactive state across Today / Calendar / Accumulate / Insights / Settings.
 * ============================================================================ */

const { MOODS, HABIT_CATALOG, getMood, getHabitMeta, moodOrbSVG, habitOrbSVG, uiIcon } = window.CadenoOrbs;

const SKINS = [
  {
    id: 'native-light', name: '日律原生', tier: 'free', dark: false, paper: false,
    swatch: 'linear-gradient(135deg,#ffffff 0%,#2FA4FF 45%,#32D583 78%,#FF6F47 100%)',
    canvas: '#ffffff', ink: '#111420', ink2: '#50586e', ink3: '#8a92a8',
    card: 'rgba(243,245,250,0.84)', inset: 'rgba(255,255,255,0.88)',
    glass: 'linear-gradient(155deg,rgba(255,255,255,0.78),rgba(248,250,255,0.56))',
    glassSolid: 'rgba(255,255,255,0.94)', glassBorder: 'rgba(255,255,255,0.92)', glassEdge: 'rgba(17,20,32,0.08)',
    glassShadow: 'inset 0 1px 0 rgba(255,255,255,0.96), inset 0 -0.5px 0 rgba(17,20,32,0.05), 0 8px 24px rgba(17,20,32,0.065), 0 1.5px 4px rgba(17,20,32,0.04)',
    laneColors: ['#2FA4FF', '#32D583', '#FF6F47'],
    trackOpacity: 0.14, tickColor: 'rgba(17,20,32,0.34)', tickMinor: 'rgba(17,20,32,0.11)',
    needle: ['#A78BFA', '#7C3AED'], chrono: false, auraRing: false
  },
  {
    id: 'deep-space', name: '静谧深空', tier: 'free', dark: true, paper: false,
    swatch: 'linear-gradient(135deg,#0c101b 0%,#2FA4FF 55%,#32D583 100%)',
    canvas: '#0d1018', ink: '#f4f6fc', ink2: '#b0b8cc', ink3: '#757e96',
    card: 'rgba(28,33,48,0.78)', inset: 'rgba(34,40,58,0.82)',
    glass: 'linear-gradient(155deg,rgba(42,49,70,0.62),rgba(24,29,44,0.50))',
    glassSolid: 'rgba(26,31,46,0.95)', glassBorder: 'rgba(255,255,255,0.17)', glassEdge: 'rgba(255,255,255,0.07)',
    glassShadow: 'inset 0 1px 0 rgba(255,255,255,0.18), 0 10px 26px rgba(0,0,0,0.38)',
    laneColors: ['#38B2FF', '#3BE08E', '#FF7E5A'],
    trackOpacity: 0.19, tickColor: 'rgba(244,246,252,0.38)', tickMinor: 'rgba(244,246,252,0.13)',
    needle: ['#C4B5FD', '#8B5CF6'], chrono: false, auraRing: false
  },
  {
    id: 'chrono-ti', name: '精密腕表', tier: 'pro', dark: true, paper: false,
    swatch: 'linear-gradient(135deg,#18191f 0%,#3a352c 55%,#d4b483 100%)',
    canvas: '#14151a', ink: '#f3efe6', ink2: '#bfb8aa', ink3: '#807a6f',
    card: 'rgba(34,35,41,0.82)', inset: 'rgba(40,41,48,0.86)',
    glass: 'linear-gradient(155deg,rgba(52,51,58,0.62),rgba(30,30,36,0.52))',
    glassSolid: 'rgba(30,31,38,0.95)', glassBorder: 'rgba(232,208,166,0.22)', glassEdge: 'rgba(255,255,255,0.07)',
    glassShadow: 'inset 0 1px 0 rgba(232,208,166,0.20), 0 10px 26px rgba(0,0,0,0.42)',
    laneColors: ['#5FA8FF', '#58D69B', '#F08C5A'],
    trackOpacity: 0.16, tickColor: 'rgba(218,188,136,0.68)', tickMinor: 'rgba(243,239,230,0.16)',
    needle: ['#F5DEB3', '#C99B53'], chrono: true, auraRing: false
  },
  {
    id: 'solar-aura', name: '昼夜极光', tier: 'pro', dark: false, paper: false,
    swatch: 'linear-gradient(135deg,#fde68a 0%,#a7f3d0 45%,#a5b4fc 80%,#f9a8d4 100%)',
    canvas: '#f9faff', ink: '#14172a', ink2: '#4f5672', ink3: '#868eab',
    card: 'rgba(242,244,252,0.80)', inset: 'rgba(255,255,255,0.86)',
    glass: 'linear-gradient(155deg,rgba(255,255,255,0.78),rgba(244,246,255,0.54))',
    glassSolid: 'rgba(255,255,255,0.94)', glassBorder: 'rgba(255,255,255,0.94)', glassEdge: 'rgba(99,102,241,0.10)',
    glassShadow: 'inset 0 1px 0 rgba(255,255,255,0.98), 0 8px 24px rgba(99,102,241,0.08)',
    laneColors: ['#2FA4FF', '#22C987', '#FF6F47'],
    trackOpacity: 0.12, tickColor: 'rgba(20,23,42,0.34)', tickMinor: 'rgba(20,23,42,0.11)',
    needle: ['#A78BFA', '#6D28D9'], chrono: false, auraRing: true
  },
  {
    id: 'morandi-jelly', name: '奶油果冻', tier: 'pro', dark: false, paper: false,
    swatch: 'linear-gradient(135deg,#fff6f0 0%,#93d5f6 42%,#9ce0c2 72%,#ffb3a7 100%)',
    canvas: '#fffaf7', ink: '#2c2420', ink2: '#6b5e58', ink3: '#a3958f',
    card: 'rgba(251,241,235,0.82)', inset: 'rgba(255,255,255,0.88)',
    glass: 'linear-gradient(155deg,rgba(255,252,249,0.80),rgba(255,244,238,0.56))',
    glassSolid: 'rgba(255,252,249,0.95)', glassBorder: 'rgba(255,255,255,0.94)', glassEdge: 'rgba(130,90,70,0.10)',
    glassShadow: 'inset 0 1px 0 rgba(255,255,255,0.98), 0 8px 24px rgba(130,90,70,0.07)',
    laneColors: ['#6EB8EC', '#6ED2A8', '#FF9888'],
    trackOpacity: 0.18, tickColor: 'rgba(44,36,32,0.30)', tickMinor: 'rgba(44,36,32,0.11)',
    needle: ['#C0A2F8', '#9573EC'], chrono: false, auraRing: false
  },
  {
    id: 'ink-paper', name: '手账纸感', tier: 'pro', dark: false, paper: true,
    swatch: 'linear-gradient(135deg,#f6f1e6 0%,#3e6b89 48%,#4b8f6d 78%,#c85a3a 100%)',
    canvas: '#f7f2e8', ink: '#231f1a', ink2: '#5d5549', ink3: '#948a7b',
    card: 'rgba(239,232,218,0.80)', inset: 'rgba(252,249,242,0.88)',
    glass: 'linear-gradient(155deg,rgba(254,251,245,0.78),rgba(243,236,222,0.56))',
    glassSolid: 'rgba(252,249,242,0.96)', glassBorder: 'rgba(255,255,255,0.82)', glassEdge: 'rgba(90,75,52,0.13)',
    glassShadow: 'inset 0 1px 0 rgba(255,255,255,0.88), 0 6px 18px rgba(60,48,30,0.07)',
    laneColors: ['#3D7AA6', '#46966E', '#D16343'],
    trackOpacity: 0.15, tickColor: 'rgba(35,31,26,0.40)', tickMinor: 'rgba(35,31,26,0.14)',
    needle: ['#8C73B8', '#5E458C'], chrono: true, auraRing: false
  }
];

const SCHEME_META = {
  A: {
    title: '方案 A · 智能三泳道',
    tag: '默认主力',
    badgeClass: '',
    barColor: '#8B5CF6',
    rationale: '<strong>默认推荐 · 保留 App Icon 基因：</strong>蓝 / 绿 / 珊瑚橙 3 层胶囊全部给时间块，按区间图着色自动分道，交叉重叠永不遮挡；排班退为极细外缘色带或仅显加班段；跨夜弧段切平口并标 <code>续昨日 / →次日</code>。',
    scores: [['普通人清爽度', 96], ['重叠日程承载', 98], ['排班/加班兼容', 92], ['图标品牌一致', 98], ['皮肤商业化', 90]]
  },
  B: {
    title: '方案 B · 双核 + 习惯星轨',
    tag: '语义可选',
    badgeClass: 'green',
    barColor: '#32D583',
    rationale: '<strong>保留为「语义分区」选项：</strong>外两环负责日程（支持 2 层重叠，超出自动出 <code>+N</code> 角标），内绿环固定留给习惯珠 + 健身/专注计时弧，一眼分清「外部安排」与「自我养成」。',
    scores: [['普通人清爽度', 92], ['重叠日程承载', 84], ['排班/加班兼容', 90], ['图标品牌一致', 94], ['皮肤商业化', 88]]
  },
  C: {
    title: '方案 C · 单主宽环分栏',
    tag: '进阶 / 皮肤旗舰',
    badgeClass: 'blue',
    barColor: '#2FA4FF',
    rationale: '<strong>保留为「进阶/皮肤旗舰」选项：</strong>1 条宽玻璃主环像圆形日历一样径向拆分子道，中央净空最大、配 Pro 皮肤最惊艳。支持在 <code>细线压缩（最多6道 +N）</code> 与 <code>上限3道 +N</code> 之间切换，避免重度重叠挤成一团。',
    scores: [['普通人清爽度', 95], ['重叠日程承载', 92], ['排班/加班兼容', 86], ['图标品牌一致', 78], ['皮肤商业化', 99]]
  }
};

function makeSeedJarBalls(persona) {
  const moodSeq = persona === 'stress'
    ? ['tired', 'calm', 'neutral', 'tired', 'joy', 'low', 'calm', 'neutral', 'calm']
    : persona === 'shift'
    ? ['neutral', 'calm', 'tired', 'joy', 'calm', 'neutral', 'joy', 'calm']
    : ['calm', 'joy', 'calm', 'neutral', 'joy', 'calm', 'tired', 'joy', 'neutral', 'calm'];
  const habitSeq = persona === 'student'
    ? ['study', 'water', 'read', 'run', 'water', 'study', 'tea', 'sleep', 'water', 'study', 'read', 'water', 'meditate']
    : ['water', 'gym', 'water', 'read', 'tea', 'water', 'meditate', 'gym', 'water', 'read', 'sleep', 'water', 'gym', 'tea'];

  const out = [];
  let idx = 1;
  moodSeq.forEach((m, i) => {
    out.push({ id: `jb-m-${idx++}`, kind: 'mood', key: m, label: `${getMood(m).name} · 12月${Math.max(1, 6 - (i % 6))}日`, period: i < 8 ? 'month' : 'year' });
  });
  habitSeq.forEach((h, i) => {
    out.push({ id: `jb-h-${idx++}`, kind: 'habit', key: h, label: `${getHabitMeta(h).label} · 12月${Math.max(1, 6 - (i % 6))}日`, period: i < 12 ? 'month' : 'year' });
  });
  // Extra historical balls for 'year' and 'all' period scaling preview!
  const histM = ['joy', 'calm', 'neutral', 'calm', 'joy', 'tired', 'calm', 'joy', 'low', 'neutral', 'calm', 'joy'];
  const histH = ['water', 'read', 'gym', 'run', 'meditate', 'tea', 'water', 'sleep', 'study', 'water', 'gym', 'read', 'water', 'run'];
  histM.forEach((m, i) => out.push({ id: `jb-ym-${idx++}`, kind: 'mood', key: m, label: `${getMood(m).name} · ${11 - (i % 10)}月`, period: i < 7 ? 'year' : 'all' }));
  histH.forEach((h, i) => out.push({ id: `jb-yh-${idx++}`, kind: 'habit', key: h, label: `${getHabitMeta(h).label} · ${11 - (i % 10)}月`, period: i < 8 ? 'year' : 'all' }));
  return out;
}

function makePersonaData(k) {
  if (k === 'shift') {
    return {
      subLabel: '农历十月廿八 · 四班二运转',
      shiftMode: 'shift',
      shiftBlock: { name: '白班', start: 480, end: 1200, color: '#2FA4FF' },
      overtime: { todayHours: 0, monthHours: 8, hourlyRate: 72, mode: 'pay' },
      mood: 'neutral',
      allDay: [],
      reminders: [
        { id: 'r1', title: '后天转夜班（备眼罩）', days: 2, dayNum: 8, color: '#8B5CF6', repeat: '倒班提醒' },
        { id: 'r2', title: '交水电燃气费', days: 6, dayNum: 12, color: '#2FA4FF', repeat: '每月' }
      ],
      habits: [
        { id: 'h1', name: '喝水', icon: 'water', val: 1250, goal: 2000, step: 250, unit: 'ml', minute: 570, done: false },
        { id: 'h2', name: '拉伸放松', icon: 'meditate', val: 1, goal: 1, step: 1, unit: '次', minute: 1320, done: true },
        { id: 'h3', name: '早睡备班', icon: 'sleep', val: 1, goal: 1, step: 1, unit: '次', minute: 1380, done: true },
        { id: 'h4', name: '步数达标', icon: 'run', val: 6, goal: 8, step: 2, unit: '千步', minute: 1080, done: false }
      ],
      events: [
        { id: 'e1', title: '交接班点检', start: 495, end: 540, kind: 'event', color: '#2FA4FF', done: true },
        { id: 'e2', title: '设备安全巡查', start: 840, end: 930, kind: 'event', color: '#FF6F47', done: false },
        { id: 'e3', title: '下班超市采买', start: 1230, end: 1290, kind: 'event', color: '#FF6F47', done: false },
        { id: 'e4', title: '拉伸放松', start: 1310, end: 1360, kind: 'timer', color: '#32D583', done: false }
      ],
      moodNotes: [
        { mood: 'neutral', text: '白班节奏稳，巡查很顺利', time: '今天 12:15' },
        { mood: 'calm', text: '昨晚睡够了 7.5 小时', time: '昨天 22:30' },
        { mood: 'joy', text: '调休那天下馆子吃顿好的', time: '12月4日' }
      ],
      milestones: [
        { date: '2026.11', title: '拿下年度安全生产之星', color: '#2FA4FF' },
        { date: '2026.08', title: '养成夜班后固定补觉节律', color: '#32D583' },
        { date: '2026.04', title: '开始用日律记录工时与倒班', color: '#8B5CF6' }
      ],
      jarBalls: makeSeedJarBalls('shift')
    };
  }
  if (k === 'student') {
    return {
      subLabel: '农历十月廿八 · 第14教学周（双周）',
      shiftMode: 'student',
      shiftBlock: { name: '教学时段', start: 480, end: 1020, color: '#8B5CF6' },
      overtime: { todayHours: 0, monthHours: 0, hourlyRate: 0, mode: 'leave' },
      mood: 'joy',
      allDay: [{ title: '期末复习倒计时 · 12天', color: '#8B5CF6', badge: '置顶' }],
      reminders: [
        { id: 'r1', title: '交算法课程论文', days: 3, dayNum: 9, color: '#FF6F47', repeat: '单次' },
        { id: 'r2', title: '四六级准考证打印', days: 5, dayNum: 11, color: '#2FA4FF', repeat: '单次' }
      ],
      habits: [
        { id: 'h1', name: '番茄自习', icon: 'study', val: 3, goal: 4, step: 1, unit: '个', minute: 900, done: false },
        { id: 'h2', name: '喝水', icon: 'water', val: 1500, goal: 1500, step: 250, unit: 'ml', minute: 600, done: true },
        { id: 'h3', name: '英语阅读', icon: 'read', val: 1, goal: 1, step: 1, unit: '篇', minute: 495, done: true },
        { id: 'h4', name: '夜跑 3km', icon: 'run', val: 0, goal: 1, step: 1, unit: '次', minute: 1200, done: false }
      ],
      events: [
        { id: 'e1', title: '机器学习导论', start: 510, end: 615, kind: 'event', color: '#2FA4FF', done: true },
        { id: 'e2', title: '图书馆高数刷题', start: 645, end: 735, kind: 'timer', color: '#32D583', done: true },
        { id: 'e3', title: '人机交互小组会', start: 870, end: 960, kind: 'event', color: '#FF6F47', done: false },
        { id: 'e4', title: '社团排练（重叠）', start: 915, end: 1005, kind: 'event', color: '#8B5CF6', done: false },
        { id: 'e5', title: '操场夜跑', start: 1185, end: 1245, kind: 'timer', color: '#32D583', done: false }
      ],
      moodNotes: [
        { mood: 'joy', text: '算法题一口气 AC 了三道！', time: '今天 11:40' },
        { mood: 'calm', text: '图书馆靠窗阳光太舒服了', time: '昨天 16:05' },
        { mood: 'tired', text: '早八有点困，喝了杯美式', time: '12月4日' }
      ],
      milestones: [
        { date: '2026.10', title: '拿到国家励志奖学金', color: '#FFB020' },
        { date: '2026.06', title: '第一次跑完校园 10 公里', color: '#14B8A6' },
        { date: '2026.03', title: '加入人机交互实验室', color: '#8B5CF6' }
      ],
      jarBalls: makeSeedJarBalls('student')
    };
  }
  if (k === 'stress') {
    return {
      subLabel: '农历十月廿八 · 重叠 & 跨天压测',
      shiftMode: 'office',
      shiftBlock: { name: '常规班', start: 540, end: 1080, color: '#2FA4FF' },
      overtime: { todayHours: 2.0, monthHours: 11.5, hourlyRate: 100, mode: 'pay' },
      mood: 'tired',
      allDay: [
        { title: '杭州出差 · 第2/3天', color: '#2FA4FF', badge: '跨3天' },
        { title: '双十二大促值守', color: '#FF6F47', badge: '全天' }
      ],
      reminders: [
        { id: 'r1', title: '退房&开差旅发票', days: 1, dayNum: 7, color: '#FF6F47', repeat: '单次' },
        { id: 'r2', title: '信用卡自动还款检查', days: 4, dayNum: 10, color: '#2FA4FF', repeat: '每月' }
      ],
      habits: [
        { id: 'h1', name: '喝水', icon: 'water', val: 1500, goal: 2000, step: 250, unit: 'ml', minute: 620, done: false },
        { id: 'h2', name: '控糖奶茶', icon: 'tea', val: 1, goal: 1, step: 1, unit: '杯', minute: 920, done: true },
        { id: 'h3', name: '睡前冥想', icon: 'meditate', val: 1, goal: 1, step: 1, unit: '次', minute: 1360, done: true },
        { id: 'h4', name: '健身拉伸', icon: 'gym', val: 0, goal: 1, step: 1, unit: '次', minute: 1230, done: false }
      ],
      events: [
        { id: 'e0', title: '跨夜上线值守', start: 0, end: 180, kind: 'event', color: '#8B5CF6', done: true, crossFromPrev: true, spanTag: '续昨日' },
        { id: 'e1', title: '核心架构评审', start: 570, end: 720, kind: 'event', color: '#2FA4FF', done: true },
        { id: 'e2', title: '供应商同步会', start: 600, end: 690, kind: 'event', color: '#32D583', done: true },
        { id: 'e3', title: '线上紧急面试', start: 630, end: 705, kind: 'event', color: '#FF6F47', done: false },
        { id: 'e4', title: '深度写方案', start: 870, end: 1005, kind: 'timer', color: '#32D583', done: false },
        { id: 'e5', title: '客户临时插单', start: 915, end: 990, kind: 'event', color: '#FF6F47', done: false },
        { id: 'e6', title: '红眼航班返程', start: 1320, end: 1440, kind: 'event', color: '#2FA4FF', done: false, crossToNext: true, spanTag: '→次日01:20' }
      ],
      moodNotes: [
        { mood: 'tired', text: '上午连开三个重叠会，下午要放空下', time: '今天 13:10' },
        { mood: 'calm', text: '上线零回滚，团队配合超赞', time: '今天 02:45' },
        { mood: 'joy', text: '西湖边散步吃了片儿川', time: '昨天 19:20' }
      ],
      milestones: [
        { date: '2026.12', title: '独立主导双十二大促稳定性保障', color: '#FF6F47' },
        { date: '2026.09', title: '晋升高级产品工程师', color: '#2FA4FF' },
        { date: '2026.05', title: '连续 30 天睡前冥想不断签', color: '#8B5CF6' }
      ],
      jarBalls: makeSeedJarBalls('stress')
    };
  }
  // Default: office 5x8
  return {
    subLabel: '农历十月廿八 · 5×8 常规作息',
    shiftMode: 'office',
    shiftBlock: { name: '常规班', start: 540, end: 1080, color: '#2FA4FF' },
    overtime: { todayHours: 1.5, monthHours: 4.5, hourlyRate: 85, mode: 'leave' },
    mood: 'calm',
    allDay: [{ title: 'Q4 绩效自评截止', color: '#FF6F47', badge: '今天' }],
    reminders: [
      { id: 'r1', title: '换双周抛隐形眼镜', days: 2, dayNum: 8, color: '#2FA4FF', repeat: '每14天' },
      { id: 'r2', title: '交房租 & 物业费', days: 5, dayNum: 11, color: '#FF6F47', repeat: '每月' },
      { id: 'r3', title: '妈妈生日买花', days: 9, dayNum: 15, color: '#FF667C', repeat: '每年' }
    ],
    habits: [
      { id: 'h1', name: '喝水', icon: 'water', val: 1500, goal: 2000, step: 250, unit: 'ml', minute: 630, done: false },
      { id: 'h2', name: '控糖奶茶', icon: 'tea', val: 1, goal: 1, step: 1, unit: '杯', minute: 880, done: true },
      { id: 'h3', name: '力量训练', icon: 'gym', val: 1, goal: 1, step: 1, unit: '次', minute: 1215, done: true },
      { id: 'h4', name: '睡前阅读', icon: 'read', val: 20, goal: 20, step: 10, unit: '分', minute: 1350, done: true },
      { id: 'h5', name: '冥想呼吸', icon: 'meditate', val: 0, goal: 1, step: 1, unit: '次', minute: 450, done: false }
    ],
    events: [
      { id: 'e1', title: '产品周会', start: 600, end: 675, kind: 'event', color: '#2FA4FF', done: true },
      { id: 'e2', title: '设计评审（交叉）', start: 630, end: 720, kind: 'event', color: '#FF6F47', done: false },
      { id: 'e3', title: '客户电话沟通', start: 900, end: 975, kind: 'event', color: '#FF6F47', done: false },
      { id: 'e4', title: '健身房力量训练', start: 1200, end: 1275, kind: 'timer', color: '#32D583', done: false }
    ],
    moodNotes: [
      { mood: 'calm', text: '把表盘交互梳理通了，心里很踏实', time: '今天 13:45' },
      { mood: 'joy', text: '中午楼下晒了二十分钟太阳', time: '昨天 12:50' },
      { mood: 'neutral', text: '普通工作日，按时下班去撸铁', time: '12月4日' }
    ],
    milestones: [
      { date: '2026.12', title: '日律 Cadeno 24h 表盘 2.0 定稿', color: '#8B5CF6' },
      { date: '2026.09', title: '搬进带阳台的朝南新家', color: '#32D583' },
      { date: '2026.06', title: '体脂降到 17%，养成力量训练习惯', color: '#FF6F47' }
    ],
    jarBalls: makeSeedJarBalls('office')
  };
}

const state = {
  activeTab: 'today',         // 'today' | 'calendar' | 'accumulate' | 'insights' | 'settings'
  scheme: 'A',                // 'A' | 'B' | 'C' (ALL 3 kept selectable!)
  cOverlapMode: 'thin',       // 'thin' (compress up to 6 + overflow) | 'cap3' (max 3 + overflow)
  tipMode: 'stop',            // 'stop' (auto on pause/up) | 'up' (on release only) | 'off'
  tipVisible: false,          // whether magnetic needle-tip pill is popped out
  cardMaterial: 'liquid',     // 'liquid' | 'frost' | 'pure'
  orbStyle: 'glass',          // 'glass' | 'clay' | 'minimal'
  persona: 'office',
  shiftStyle: 'overtime',
  centerMode: 'smart',
  cornerStyle: 'glass',
  skinId: 'native-light',
  nowMinute: 14 * 60 + 25,
  scrubMinute: null,
  selectedId: null,
  focusedLane: null,
  demoSpin: false,
  drag: null,
  // Calendar state (edge-to-edge cardless month grid + week view + cycle generator)
  calViewMode: 'month',       // 'month' | 'week'
  calSelectedDay: 6,
  calLayers: { shift: true, habits: true, mood: true, reminders: true },
  // Accumulate state
  jarView: 'jar',             // 'jar' | 'rings'
  jarPeriod: 'month',         // 'month' | 'year' | 'all'
  jarScope: 'all',            // 'all' | 'mood' | 'habit' | 'habit:<iconKey>'
  showAllMoodNotes: false,
  // Insights state
  insightsLens: 'overview',   // 'overview' | 'work' | 'mood'
  insightsMonth: 12,
  data: makePersonaData('office'),
  decisions: {
    arch: '三套全保留 · A 为默认免费，B/C 可自由切换（C 配 Pro 皮肤）',
    cOverlap: '细线弹性压缩（4–6 条收细，超出 6 条出 +N 气泡）',
    pointerTip: '拖动停驻 / 松手在针尖外侧弹出液态玻璃新建浮窗 + 点空白自动归位',
    material: '首页卡片与角标统一采用苹果液态玻璃质感（允许在设置切柔和磨砂）',
    orbStyle: '清透琉璃微颜（光学焦散底光 + 柔和深色微表情 + 矢量习惯球）',
    accumulate: '采用瘦身版：顶栏 3 排合 1 排 + 纯净物理大罐 + 单条分合胶囊',
    insights: '采用 3 透镜版（总览 / 工时加班 / 习惯情绪），告别 7 卡平铺',
    modal: '高频原地气泡 + 新建紧凑半浮卡，重型页保留 Push'
  }
};

let jarSim = null;
let pointerPauseTimer = null;
let draftColor = '#8B5CF6';
let toastTimer = null;

/* ===== Helpers ===== */
const getSkin = () => SKINS.find(s => s.id === state.skinId) || SKINS[0];
const fmtTime = (m) => {
  const c = Math.max(0, Math.min(1440, Math.round(m)));
  if (c === 1440) return '24:00';
  return `${String(Math.floor(c / 60)).padStart(2, '0')}:${String(c % 60).padStart(2, '0')}`;
};
const snap = (m, step = 15) => Math.max(0, Math.min(1440, Math.round(m / step) * step));
const polar = (cx, cy, r, minute) => {
  const rad = ((minute / 1440) * 360 - 90) * Math.PI / 180;
  return { x: cx + r * Math.cos(rad), y: cy + r * Math.sin(rad) };
};
const pointToMinute = (x, y, cx, cy) => {
  let deg = Math.atan2(y - cy, x - cx) * 180 / Math.PI + 90;
  if (deg < 0) deg += 360;
  return Math.round((deg / 360) * 1440) % 1440;
};
const arcPath = (cx, cy, r, startM, endM) => {
  const s = Math.max(0, Math.min(1440, startM));
  const e = Math.max(s + 2, Math.min(1440, endM));
  if (e - s >= 1438) {
    return `M ${cx} ${cy - r} A ${r} ${r} 0 1 1 ${cx - 0.01} ${cy - r}`;
  }
  const p1 = polar(cx, cy, r, s);
  const p2 = polar(cx, cy, r, e);
  const large = (e - s) > 720 ? 1 : 0;
  return `M ${p1.x.toFixed(2)} ${p1.y.toFixed(2)} A ${r} ${r} 0 ${large} 1 ${p2.x.toFixed(2)} ${p2.y.toFixed(2)}`;
};
const sectorPath = (cx, cy, rIn, rOut, startM, endM) => {
  const large = (endM - startM) > 720 ? 1 : 0;
  const s = polar(cx, cy, rOut, startM), e = polar(cx, cy, rOut, endM);
  const ei = polar(cx, cy, rIn, endM), si = polar(cx, cy, rIn, startM);
  return `M ${s.x.toFixed(2)} ${s.y.toFixed(2)} A ${rOut} ${rOut} 0 ${large} 1 ${e.x.toFixed(2)} ${e.y.toFixed(2)} L ${ei.x.toFixed(2)} ${ei.y.toFixed(2)} A ${rIn} ${rIn} 0 ${large} 0 ${si.x.toFixed(2)} ${si.y.toFixed(2)} Z`;
};

function getLiveEvents() {
  return state.data.events.map(e => {
    if (state.drag && state.drag.id === e.id && (state.drag.type === 'start' || state.drag.type === 'end' || state.drag.type === 'move')) {
      return { ...e, start: state.drag.curStart, end: state.drag.curEnd };
    }
    return e;
  });
}

/* Interval graph lane assignment returning { placed, overflows } */
function assignLanesWithOverflow(events, maxLanes) {
  const sorted = [...events].sort((a, b) => a.start - b.start || (b.end - b.start) - (a.end - a.start));
  const laneEnds = Array(maxLanes).fill(-1);
  const placed = [];
  const overflowItems = [];
  for (const ev of sorted) {
    let found = -1;
    for (let i = 0; i < maxLanes; i++) {
      if (laneEnds[i] <= ev.start + 1) { found = i; break; }
    }
    if (found >= 0) {
      laneEnds[found] = ev.end;
      placed.push({ ...ev, lane: found });
    } else {
      overflowItems.push(ev);
    }
  }
  return { placed, overflows: groupOverflows(overflowItems) };
}

/* Scheme C connected-component radial sub-lane assignment with graceful cap! */
function assignSubLanesC(events, maxCols) {
  const sorted = [...events].sort((a, b) => a.start - b.start || (b.end - b.start) - (a.end - a.start));
  const groups = [];
  let cur = [], curMax = -1;
  for (const ev of sorted) {
    if (!cur.length || ev.start < curMax - 1) {
      cur.push(ev);
      curMax = Math.max(curMax, ev.end);
    } else {
      groups.push(cur);
      cur = [ev];
      curMax = ev.end;
    }
  }
  if (cur.length) groups.push(cur);

  const placed = [];
  const overflowItems = [];
  for (const grp of groups) {
    const colEnds = [];
    const gPlaced = [];
    for (const ev of grp) {
      let c = colEnds.findIndex(end => end <= ev.start + 1);
      if (c === -1) {
        if (colEnds.length < maxCols) {
          c = colEnds.length;
          colEnds.push(ev.end);
        } else {
          overflowItems.push(ev);
          continue;
        }
      } else {
        colEnds[c] = ev.end;
      }
      gPlaced.push({ ...ev, col: c });
    }
    const cols = Math.max(1, colEnds.length);
    gPlaced.forEach(item => placed.push({ ...item, cols }));
  }
  return { placed, overflows: groupOverflows(overflowItems) };
}

function groupOverflows(items) {
  if (!items.length) return [];
  const sorted = [...items].sort((a, b) => a.start - b.start);
  const clusters = [];
  for (const ev of sorted) {
    const last = clusters[clusters.length - 1];
    if (last && ev.start < last.end + 30) {
      last.items.push(ev);
      last.end = Math.max(last.end, ev.end);
    } else {
      clusters.push({ start: ev.start, end: ev.end, items: [ev] });
    }
  }
  return clusters.map(c => ({ mid: (c.start + c.end) / 2, count: c.items.length, start: c.start, end: c.end }));
}

/* ===== Build 24h Dial SVG (returns overflow clusters for optional badge layer) ===== */
function buildDialSVG(svgEl, scheme, opts = {}) {
  if (!svgEl) return [];
  const interactive = !!opts.interactive;
  const mini = !!opts.mini;
  const uid = opts.uid || 'main';
  const skin = getSkin();
  const cx = 172, cy = 172;
  const outR = 113, midR = 94, inR = 76;
  const events = opts.customEvents || getLiveEvents();
  const pointerMin = (interactive && state.scrubMinute != null) ? state.scrubMinute : state.nowMinute;
  const shift = state.data.shiftBlock;
  const otHours = state.data.shiftMode === 'office' ? state.data.overtime.todayHours : 0;

  let defs = `
    <linearGradient id="needleGrad-${uid}" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0%" stop-color="${skin.needle[0]}" stop-opacity="0.90"/>
      <stop offset="52%" stop-color="${skin.needle[1]}" stop-opacity="0.72"/>
      <stop offset="100%" stop-color="${skin.needle[0]}" stop-opacity="0.88"/>
    </linearGradient>
    <filter id="glow-${uid}" x="-40%" y="-40%" width="180%" height="180%">
      <feDropShadow dx="0" dy="2" stdDeviation="3.5" flood-color="${skin.needle[1]}" flood-opacity="${skin.dark ? 0.55 : 0.34}"/>
    </filter>
  `;
  let body = '';

  if (skin.auraRing) {
    defs += `
      <linearGradient id="aura-${uid}" x1="0" y1="0" x2="1" y2="1">
        <stop offset="0%" stop-color="#fde68a" stop-opacity="0.34"/>
        <stop offset="38%" stop-color="#a7f3d0" stop-opacity="0.30"/>
        <stop offset="72%" stop-color="#a5b4fc" stop-opacity="0.32"/>
        <stop offset="100%" stop-color="#f9a8d4" stop-opacity="0.28"/>
      </linearGradient>
    `;
    body += `<circle cx="${cx}" cy="${cy}" r="127" fill="none" stroke="url(#aura-${uid})" stroke-width="14"/>`;
  }

  // Day/night subtle sector wash
  if (!mini && state.shiftStyle === 'sector' && shift) {
    body += `<path d="${sectorPath(cx, cy, 58, 126, shift.start, shift.end)}" fill="${shift.color}" opacity="${skin.dark ? 0.14 : 0.08}"/>`;
    body += `<path d="${sectorPath(cx, cy, 58, 126, 0, 420)}" fill="#6366F1" opacity="${skin.dark ? 0.10 : 0.045}"/>`;
  }

  // Ultra-thin 4px outer shift rim
  if (!mini && state.shiftStyle === 'rim' && shift) {
    body += `<path d="${arcPath(cx, cy, 128, shift.start, shift.end)}" fill="none" stroke="${shift.color}" stroke-width="4" stroke-linecap="round" opacity="0.58"/>`;
  }

  // Overtime amber extension arc
  if (!mini && state.shiftStyle !== 'off' && otHours > 0 && shift) {
    const otStart = shift.end;
    const otEnd = Math.min(1438, shift.end + otHours * 60);
    const otR = 128;
    body += `<path d="${arcPath(cx, cy, otR, otStart, otEnd)}" fill="none" stroke="#FFB020" stroke-width="5.5" stroke-linecap="round" opacity="0.96"/>`;
    if (interactive) {
      const tip = polar(cx, cy, otR + 13, (otStart + otEnd) / 2);
      const anchor = tip.x < cx - 18 ? 'end' : (tip.x > cx + 18 ? 'start' : 'middle');
      const tx = tip.x < cx - 18 ? tip.x + 4 : (tip.x > cx + 18 ? tip.x - 4 : tip.x);
      body += `<text x="${tx.toFixed(1)}" y="${tip.y.toFixed(1)}" text-anchor="${anchor}" dominant-baseline="central" font-size="8.6" font-weight="800" fill="#D97706">+${otHours}h</text>`;
    }
  }

  // Horological ticks
  if (!mini) {
    const totalTicks = skin.chrono ? 48 : 24;
    for (let i = 0; i < totalTicks; i++) {
      const m = (i / totalTicks) * 1440;
      const isMajor = m % 360 === 0;
      const isMid = !isMajor && m % 180 === 0;
      const isHour = m % 60 === 0;
      const tIn = 134;
      const tOut = isMajor ? 142 : (isMid ? 139.5 : (isHour ? 137.5 : 136));
      const p1 = polar(cx, cy, tIn, m);
      const p2 = polar(cx, cy, tOut, m);
      body += `<line x1="${p1.x.toFixed(1)}" y1="${p1.y.toFixed(1)}" x2="${p2.x.toFixed(1)}" y2="${p2.y.toFixed(1)}" stroke="${isMajor ? skin.tickColor : skin.tickMinor}" stroke-width="${isMajor ? 2 : (isHour ? 1.1 : 0.7)}" stroke-linecap="round"/>`;
      if (isMajor) {
        const lp = polar(cx, cy, 153, m);
        const lbl = String(Math.round(m / 60)).padStart(2, '0');
        body += `<text x="${lp.x.toFixed(1)}" y="${lp.y.toFixed(1)}" text-anchor="middle" dominant-baseline="central" font-size="10.5" font-weight="800" fill="${skin.ink2}" font-family="ui-rounded,-apple-system,sans-serif">${lbl}</text>`;
      }
    }
    // Reminder pulse dot near TL badge (22:00)
    if (state.data.reminders.length > 0 && state.data.reminders[0].days <= 2) {
      const rp = polar(cx, cy, 138, 1320);
      body += `<circle cx="${rp.x.toFixed(1)}" cy="${rp.y.toFixed(1)}" r="5.6" fill="${state.data.reminders[0].color}" opacity="0.20"/>`;
      body += `<circle cx="${rp.x.toFixed(1)}" cy="${rp.y.toFixed(1)}" r="3.1" fill="${state.data.reminders[0].color}" opacity="0.90"/>`;
    }
  }

  const drawArc = (item, r, w, laneColor, laneIdx) => {
    const isSel = interactive && state.selectedId === item.id;
    const dimmed = interactive && ((state.selectedId && !isSel) || (state.focusedLane !== null && state.focusedLane !== laneIdx));
    const alpha = item.done ? (dimmed ? 0.16 : 0.44) : (dimmed ? 0.22 : 0.95);
    const d = arcPath(cx, cy, r, item.start, item.end);
    const cap = (item.crossFromPrev || item.crossToNext) ? 'butt' : 'round';
    const sw = isSel ? w + 2.4 : w;

    let out = '';
    if (isSel) {
      out += `<path d="${d}" fill="none" stroke="${laneColor}" stroke-width="${w + 8}" stroke-linecap="${cap}" opacity="0.24"/>`;
    }
    out += `<g opacity="${alpha}">`;
    out += `<path d="${d}" fill="none" stroke="${laneColor}" stroke-width="${sw}" stroke-linecap="${cap}" ${interactive ? `data-arc-id="${item.id}" style="cursor:pointer;"` : ''}/>`;
    if (item.crossFromPrev) {
      const pe = polar(cx, cy, r, item.end);
      out += `<circle cx="${pe.x.toFixed(2)}" cy="${pe.y.toFixed(2)}" r="${(sw / 2).toFixed(2)}" fill="${laneColor}" pointer-events="none"/>`;
    }
    if (item.crossToNext) {
      const ps = polar(cx, cy, r, item.start);
      out += `<circle cx="${ps.x.toFixed(2)}" cy="${ps.y.toFixed(2)}" r="${(sw / 2).toFixed(2)}" fill="${laneColor}" pointer-events="none"/>`;
    }
    out += `</g>`;
    if (!dimmed && !mini && w >= 6) {
      out += `<path d="${d}" fill="none" stroke="#ffffff" stroke-width="${Math.max(1.3, w * 0.19)}" stroke-linecap="${cap}" opacity="${skin.dark ? 0.18 : 0.28}" pointer-events="none"/>`;
    }
    if (!mini && item.crossFromPrev) {
      const ps = polar(cx, cy, r, item.start + 6);
      out += `<circle cx="${ps.x.toFixed(2)}" cy="${ps.y.toFixed(2)}" r="${Math.min(2.2, w * 0.22)}" fill="#fff" opacity="0.92" pointer-events="none"/>`;
    }
    if (!mini && item.crossToNext) {
      const pe = polar(cx, cy, r, item.end - 8);
      out += `<circle cx="${pe.x.toFixed(2)}" cy="${pe.y.toFixed(2)}" r="${Math.min(2.2, w * 0.22)}" fill="#fff" opacity="0.92" pointer-events="none"/>`;
    }
    if (isSel) {
      const pStart = polar(cx, cy, r, item.start);
      const pEnd = polar(cx, cy, r, item.end);
      out += `
        <circle cx="${pStart.x.toFixed(1)}" cy="${pStart.y.toFixed(1)}" r="8.5" fill="#fff" stroke="${laneColor}" stroke-width="3" data-handle="start" data-arc-id="${item.id}" style="cursor:grab;"/>
        <circle cx="${pEnd.x.toFixed(1)}" cy="${pEnd.y.toFixed(1)}" r="8.5" fill="#fff" stroke="${laneColor}" stroke-width="3" data-handle="end" data-arc-id="${item.id}" style="cursor:grab;"/>
      `;
    }
    return out;
  };

  let overflows = [];

  if (scheme === 'A') {
    const radii = [outR, midR, inR];
    const widths = mini ? [20, 18, 16] : [15.5, 14.5, 13.5];
    for (let i = 0; i < 3; i++) {
      const dim = interactive && state.focusedLane !== null && state.focusedLane !== i;
      body += `<circle cx="${cx}" cy="${cy}" r="${radii[i]}" fill="none" stroke="${skin.laneColors[i]}" stroke-width="${widths[i]}" opacity="${dim ? skin.trackOpacity * 0.4 : skin.trackOpacity}"/>`;
    }
    if (!mini) {
      const hR = inR - 9.8;
      state.data.habits.filter(h => h.val > 0).forEach(h => {
        const p = polar(cx, cy, hR, h.minute);
        body += `<circle cx="${p.x.toFixed(1)}" cy="${p.y.toFixed(1)}" r="2.8" fill="${skin.laneColors[1]}" stroke="${skin.canvas}" stroke-width="1.1" opacity="${h.done ? 0.92 : 0.42}"/>`;
      });
    }
    const res = assignLanesWithOverflow(events, 3);
    overflows = res.overflows;
    res.placed.forEach(item => {
      const arcCol = item.customColor ? item.color : skin.laneColors[item.lane];
      body += drawArc(item, radii[item.lane], widths[item.lane], arcCol, item.lane);
    });
  } else if (scheme === 'B') {
    const radii = [outR, midR, inR];
    const widths = [16, 15, 12.5];
    const trackCols = [skin.laneColors[0], skin.laneColors[2], skin.laneColors[1]];
    for (let i = 0; i < 3; i++) {
      const dim = interactive && state.focusedLane !== null && state.focusedLane !== i;
      body += `<circle cx="${cx}" cy="${cy}" r="${radii[i]}" fill="none" stroke="${trackCols[i]}" stroke-width="${widths[i]}" opacity="${dim ? skin.trackOpacity * 0.4 : skin.trackOpacity}"/>`;
    }
    const scheds = events.filter(e => e.kind === 'event');
    const timers = events.filter(e => e.kind === 'timer');
    const res = assignLanesWithOverflow(scheds, 2);
    overflows = res.overflows;
    res.placed.forEach(item => {
      const arcCol = item.customColor ? item.color : trackCols[item.lane];
      body += drawArc(item, radii[item.lane], widths[item.lane], arcCol, item.lane);
    });
    timers.forEach(item => {
      body += drawArc(item, inR, widths[2], skin.laneColors[1], 2);
    });
    if (!mini) {
      state.data.habits.forEach(h => {
        const p = polar(cx, cy, inR, h.minute);
        body += `<circle cx="${p.x.toFixed(1)}" cy="${p.y.toFixed(1)}" r="${h.done ? 5.6 : 4.0}" fill="${h.done ? skin.laneColors[1] : skin.canvas}" stroke="${skin.laneColors[1]}" stroke-width="2" opacity="0.96"/>`;
      });
    }
  } else if (scheme === 'C') {
    const mainR = 98, mainW = 38;
    const doneCount = state.data.habits.filter(h => h.done).length;
    const hRatio = state.data.habits.length ? doneCount / state.data.habits.length : 0;
    const focusHabit = interactive && state.focusedLane === 1;
    const dimHabit = interactive && state.focusedLane === 0;
    const dimMain = interactive && state.focusedLane === 1;

    body += `<circle cx="${cx}" cy="${cy}" r="123" fill="none" stroke="${skin.laneColors[1]}" stroke-width="${focusHabit ? 4.6 : 3}" opacity="${dimHabit ? 0.06 : 0.16}"/>`;
    if (hRatio > 0) {
      body += `<path d="${arcPath(cx, cy, 123, 0, Math.max(20, hRatio * 1438))}" fill="none" stroke="${skin.laneColors[1]}" stroke-width="${focusHabit ? 4.8 : 3}" stroke-linecap="round" opacity="${dimHabit ? 0.18 : 0.92}"/>`;
    }
    body += `<circle cx="${cx}" cy="${cy}" r="${mainR}" fill="none" stroke="${skin.ink}" stroke-width="${mainW}" opacity="${dimMain ? 0.025 : (skin.dark ? 0.08 : 0.045)}"/>`;
    body += `<circle cx="${cx}" cy="${cy}" r="${mainR + mainW / 2}" fill="none" stroke="${skin.ink}" stroke-width="0.8" opacity="${dimMain ? 0.03 : 0.09}"/>`;
    body += `<circle cx="${cx}" cy="${cy}" r="${mainR - mainW / 2}" fill="none" stroke="${skin.ink}" stroke-width="0.8" opacity="${dimMain ? 0.03 : 0.09}"/>`;

    const maxCols = state.cOverlapMode === 'cap3' ? 3 : 6;
    const res = assignSubLanesC(events, maxCols);
    overflows = res.overflows;
    res.placed.forEach(item => {
      // Dynamic thin-line compression when 4..6 concurrent events stack!
      const isFine = item.cols >= 4;
      const gap = isFine ? 1.5 : 2.6;
      const pad = isFine ? 4 : 6;
      const subW = Math.max(3.6, (mainW - pad - (item.cols - 1) * gap) / item.cols);
      const rStart = mainR + (mainW - pad) / 2 - subW / 2;
      const r = rStart - item.col * (subW + gap);
      const col = item.kind === 'timer' ? skin.laneColors[1] : (item.color || skin.laneColors[item.col % 3]);
      body += drawArc(item, r, subW, col, 0);
    });
  }

  // Non-interactive compare dial overflow chip inside SVG
  if (!interactive && !mini && overflows.length) {
    overflows.forEach(ov => {
      const p = polar(cx, cy, 130, ov.mid);
      body += `<g>
        <rect x="${(p.x - 13).toFixed(1)}" y="${(p.y - 8).toFixed(1)}" width="26" height="16" rx="8" fill="#7C3AED" stroke="#fff" stroke-width="1.5"/>
        <text x="${p.x.toFixed(1)}" y="${p.y.toFixed(1)}" text-anchor="middle" dominant-baseline="central" font-size="8.5" font-weight="800" fill="#fff">+${ov.count}</text>
      </g>`;
    });
  }

  // Live "drag-to-draw new arc" preview
  if (interactive && state.drag && state.drag.type === 'draw' && state.drag.curEnd > state.drag.curStart + 8) {
    const rDraw = scheme === 'C' ? 98 : midR;
    body += `<path d="${arcPath(cx, cy, rDraw, state.drag.curStart, state.drag.curEnd)}" fill="none" stroke="#8B5CF6" stroke-width="15" stroke-linecap="round" opacity="0.65"/>`;
    const ps = polar(cx, cy, rDraw, state.drag.curStart);
    const pe = polar(cx, cy, rDraw, state.drag.curEnd);
    body += `<circle cx="${ps.x.toFixed(1)}" cy="${ps.y.toFixed(1)}" r="6" fill="#fff" stroke="#8B5CF6" stroke-width="2.5"/>`;
    body += `<circle cx="${pe.x.toFixed(1)}" cy="${pe.y.toFixed(1)}" r="6" fill="#fff" stroke="#8B5CF6" stroke-width="2.5"/>`;
  }

  // Translucent Purple Glass Pointer (crisp 9.5px blade + glowing tip pulse when paused)
  if (!mini) {
    const deg = (pointerMin / 1440) * 360;
    const isScrub = interactive && state.scrubMinute != null;
    const bw = isScrub ? 11 : 9.5;
    const bladeTop = cy - 130;
    const bladeH = 74;
    const tipOuter = isScrub && state.tipVisible && state.tipMode !== 'off';
    body += `
      <g transform="rotate(${deg.toFixed(3)} ${cx} ${cy})" ${interactive ? 'data-pointer="true" style="cursor:grab;"' : ''}>
        ${interactive ? `<rect x="${cx - 19}" y="${bladeTop - 10}" width="38" height="${bladeH + 18}" fill="transparent"/>` : ''}
        ${tipOuter ? `<circle cx="${cx}" cy="${bladeTop - 2}" r="9" fill="${skin.needle[1]}" opacity="0.22"/><line x1="${cx}" y1="${bladeTop - 1}" x2="${cx}" y2="${bladeTop - 14}" stroke="${skin.needle[1]}" stroke-width="1.8" stroke-dasharray="2 2" opacity="0.8"/>` : ''}
        <rect x="${cx - bw / 2}" y="${bladeTop}" width="${bw}" height="${bladeH}" rx="${bw / 2}" fill="url(#needleGrad-${uid})" stroke="rgba(255,255,255,0.88)" stroke-width="1.15" filter="url(#glow-${uid})"/>
        <rect x="${cx - bw / 2 + 2}" y="${bladeTop + 7}" width="1.9" height="${bladeH - 14}" rx="1" fill="rgba(255,255,255,0.62)" pointer-events="none"/>
        <circle cx="${cx}" cy="${bladeTop + 6.5}" r="${isScrub ? 3.8 : 3.1}" fill="#ffffff" stroke="${skin.needle[1]}" stroke-width="1.7" pointer-events="none"/>
      </g>
    `;
  }

  svgEl.innerHTML = `<defs>${defs}</defs>${body}`;
  return overflows;
}

/* ===== Apply Global Phone Theme Vars ===== */
function syncPhoneTheme() {
  const skin = getSkin();
  const screen = document.getElementById('phoneScreen');
  screen.className = `phone-screen mat-${state.cardMaterial}${skin.dark ? ' is-dark' : ''}${skin.paper ? ' is-paper' : ''}`;
  screen.style.setProperty('--p-canvas', skin.canvas);
  screen.style.setProperty('--p-ink', skin.ink);
  screen.style.setProperty('--p-ink-2', skin.ink2);
  screen.style.setProperty('--p-ink-3', skin.ink3);
  screen.style.setProperty('--p-card', skin.card);
  screen.style.setProperty('--p-inset', skin.inset);
  screen.style.setProperty('--p-glass', skin.glass);
  screen.style.setProperty('--p-glass-solid', skin.glassSolid);
  screen.style.setProperty('--p-glass-border', skin.glassBorder);
  screen.style.setProperty('--p-glass-edge', skin.glassEdge);
  screen.style.setProperty('--p-glass-shadow', skin.glassShadow);
  document.getElementById('statusClock').textContent = fmtTime(state.nowMinute);
}

/* ===== Render Floating Bottom Tab Bar ===== */
function renderTabbar() {
  const tabs = [
    ['today', '今日', 'sun'],
    ['calendar', '日历', 'calendar'],
    ['accumulate', '积攒', 'jar'],
    ['insights', '洞察', 'insights'],
    ['settings', '设置', 'settings']
  ];
  document.getElementById('phoneTabbar').innerHTML = tabs.map(([id, label, icon]) => `
    <button class="tab-item ${state.activeTab === id ? 'active' : ''}" onclick="setActiveTab('${id}')">
      ${uiIcon(icon, 18, 'currentColor', state.activeTab === id ? 2.15 : 1.75)}
      <span>${label}</span>
    </button>
  `).join('');

  document.querySelectorAll('#tabMirror .mirror-btn').forEach(b => {
    b.classList.toggle('active', b.dataset.tab === state.activeTab);
  });
}

/* ===== Contextual Right-Panel Audit Banner when viewing Tabs 2..5 ===== */
function renderTabAuditCard() {
  const card = document.getElementById('tabAuditCard');
  if (state.activeTab === 'today') {
    card.style.display = 'none';
    return;
  }
  card.style.display = 'block';
  if (state.activeTab === 'accumulate') {
    card.innerHTML = `
      <div class="ctrl-head">
        <span class="ctrl-title">正在审计：积攒页（物理玻璃球罐 · 去乱重构）</span>
        <span class="tab-audit-pill">顶栏 3 排 → 1 排</span>
      </div>
      <div style="font-size:12px;color:var(--ink-2);margin-bottom:10px;">
        球径随当前周期球数<b>动态缩放</b>（切换「月 / 年 / 全部」看大小变化），点罐子里任意一颗琉璃球可弹跳查看来源，点下方习惯卡片可<b>单罐隔离</b>，点 <code>+</code> 直接从罐口掉入一颗新球。
      </div>
      <div class="pill-group">
        <button class="ctrl-pill action" onclick="dropRandomBall('mood')">＋ 掉入心情球</button>
        <button class="ctrl-pill action" onclick="dropRandomBall('habit')">＋ 掉入习惯球</button>
        <button class="ctrl-pill action" onclick="shakeJar()">摇一摇玻璃罐</button>
        <button class="ctrl-pill ${state.jarView === 'rings' ? 'active' : ''}" onclick="toggleJarView()">${state.jarView === 'jar' ? '切：同心圆习惯环' : '切回：物理球罐'}</button>
        <button class="ctrl-pill ${state.jarPeriod === 'all' ? 'active' : ''}" onclick="setJarPeriod(state.jarPeriod === 'all' ? 'month' : 'all')">${state.jarPeriod === 'all' ? '切回：12月（大球）' : '试：全部累计（小球缩放）'}</button>
      </div>
    `;
  } else if (state.activeTab === 'insights') {
    card.innerHTML = `
      <div class="ctrl-head">
        <span class="ctrl-title">正在审计：洞察页（3 透镜重构 · 告别 7 卡平铺）</span>
        <span class="tab-audit-pill">信息层级清晰</span>
      </div>
      <div style="font-size:12px;color:var(--ink-2);margin-bottom:10px;">
        去掉重复的「生成海报」按钮，把 7 张大卡片收进 <b>总览 / 工时加班 / 习惯情绪</b> 三个轻透镜；切上方用户画像（「5×8 上班族」⇄「四班二运转」）看「工时加班」自动换口径。
      </div>
      <div class="pill-group">
        <button class="ctrl-pill ${state.insightsLens === 'overview' ? 'active' : ''}" onclick="setInsightsLens('overview')">总览</button>
        <button class="ctrl-pill ${state.insightsLens === 'work' ? 'active' : ''}" onclick="setInsightsLens('work')">工时与加班</button>
        <button class="ctrl-pill ${state.insightsLens === 'mood' ? 'active' : ''}" onclick="setInsightsLens('mood')">习惯与情绪</button>
        <button class="ctrl-pill action" onclick="openSharePosterPopover()">试：生成分享海报</button>
      </div>
    `;
  } else if (state.activeTab === 'calendar') {
    card.innerHTML = `
      <div class="ctrl-head">
        <span class="ctrl-title">正在审计：日历页（无卡片铺满 + 周视图 + 循环排班）</span>
        <span class="tab-audit-pill">已同步 iOS 终版</span>
      </div>
      <div style="font-size:12px;color:var(--ink-2);margin-bottom:10px;">
        保持你喜欢的<b>全宽无卡片铺满月历</b>；顶栏新增 <b>月 / 周</b> 一键切七列周视图、保留 <b>循环排班</b>（✦）直达按钮，图层与批量多选收进右上角气泡。
      </div>
      <div class="pill-group">
        <button class="ctrl-pill ${state.calViewMode === 'month' ? 'active' : ''}" onclick="setCalViewMode('month')">月视图（无卡片铺满）</button>
        <button class="ctrl-pill ${state.calViewMode === 'week' ? 'active' : ''}" onclick="setCalViewMode('week')">周视图（七列时间轴）</button>
        <button class="ctrl-pill action" onclick="openCycleGeneratorPopover()">试：循环排班</button>
        <button class="ctrl-pill action" onclick="openCalendarLayersPopover()">试：图层气泡</button>
      </div>
    `;
  } else if (state.activeTab === 'settings') {
    card.innerHTML = `
      <div class="ctrl-head">
        <span class="ctrl-title">正在审计：设置页（表盘架构 &amp; 球体风格集中入口）</span>
        <span class="tab-audit-pill">真实开关联动</span>
      </div>
      <div style="font-size:12px;color:var(--ink-2);">
        里面每一项开关（排班模式、5×8 调休/加班费换算、三套表盘架构、琉璃球风格、液态玻璃材质）都可以直接点，并实时联动前面 4 个页面。
      </div>
    `;
  }
}

/* ===== TAB 1: TODAY ===== */
function renderTodayTab(vp) {
  const skin = getSkin();
  const liveEvts = getLiveEvents();
  const allDayHtml = state.data.allDay.length
    ? `<div class="allday-strip">${state.data.allDay.map(a => `
        <div class="allday-chip lg-surface" style="color:${a.color};">
          <i style="background:${a.color};"></i>
          <span>${a.title}</span>
          <span class="ad-badge">· ${a.badge}</span>
        </div>
      `).join('')}</div>`
    : '';

  const cCls = state.cornerStyle === 'hidden' ? 'hidden-slot' : (state.cornerStyle === 'plain' ? 'plain' : 'lg-surface');
  const topRem = state.data.reminders[0];
  const tlHtml = topRem
    ? `<span class="c-icon-badge" style="background:${topRem.color}1e;color:${topRem.color};">${uiIcon('bell', 13, 'currentColor', 2.1)}</span>
       <span class="c-text"><span class="c-label" style="color:${topRem.color};">${topRem.days}天后提醒</span><span class="c-val">${topRem.title}</span></span>`
    : `<span class="c-icon-badge" style="background:rgba(139,92,246,0.14);color:#8B5CF6;">${uiIcon('bell', 13, 'currentColor', 2.1)}</span>
       <span class="c-text"><span class="c-label">提醒雷达</span><span class="c-val">+ 记提醒</span></span>`;

  const doneH = state.data.habits.filter(h => h.done).length;
  const totH = Math.max(1, state.data.habits.length);
  const circ = 2 * Math.PI * 9;
  const dash = (doneH / totH) * circ;
  const trHtml = `
    <span class="c-text right"><span class="c-label">今日习惯</span><span class="c-val">${doneH}/${totH} 已成</span></span>
    <svg width="24" height="24" viewBox="0 0 24 24" style="flex-shrink:0;">
      <circle cx="12" cy="12" r="9" fill="none" stroke="${skin.laneColors[1]}" stroke-opacity="0.22" stroke-width="3"/>
      <circle cx="12" cy="12" r="9" fill="none" stroke="${skin.laneColors[1]}" stroke-width="3" stroke-linecap="round"
              stroke-dasharray="${dash.toFixed(1)} ${circ.toFixed(1)}" transform="rotate(-90 12 12)"/>
    </svg>`;

  const moodObj = getMood(state.data.mood);
  const blHtml = `${moodOrbSVG(moodObj.id, 25, state.orbStyle)}<span class="c-text"><span class="c-label">心情琉璃</span><span class="c-val">${moodObj.short}</span></span>`;

  let brHtml = '';
  if (state.data.shiftMode === 'office') {
    const ot = state.data.overtime;
    const unit = ot.mode === 'leave' ? `可调休 ${ot.monthHours}h` : `加班费 ¥${Math.round(ot.monthHours * ot.hourlyRate)}`;
    brHtml = `<span class="c-text right"><span class="c-label" style="color:#D97706;">${ot.todayHours > 0 ? `今日+${ot.todayHours}h` : '轻记加班'}</span><span class="c-val">${unit}</span></span>
              <span class="c-icon-badge" style="background:rgba(255,176,32,0.18);color:#D97706;">${uiIcon('bolt', 13, 'currentColor', 2)}</span>`;
  } else if (state.data.shiftMode === 'shift') {
    const sb = state.data.shiftBlock || { name: '休息', start: 0, end: 0 };
    const sub = sb.end > 0 ? `${sb.name} ${fmtTime(sb.start).slice(0,2)}-${fmtTime(sb.end).slice(0,2)}` : '今日休息';
    brHtml = `<span class="c-text right"><span class="c-label" style="color:#2FA4FF;">今日班次</span><span class="c-val">${sub}</span></span>
              <span class="c-icon-badge" style="background:rgba(47,164,255,0.16);color:#2FA4FF;">${uiIcon('repeat', 12, 'currentColor', 2.1)}</span>`;
  } else {
    brHtml = `<span class="c-text right"><span class="c-label" style="color:#8B5CF6;">番茄专注</span><span class="c-val">25:00</span></span>
              <span class="c-icon-badge" style="background:rgba(139,92,246,0.16);color:#8B5CF6;">${uiIcon('timer', 13, 'currentColor', 2.1)}</span>`;
  }

  // Center readout
  let centerHtml = '';
  const selEvt = state.selectedId ? liveEvts.find(e => e.id === state.selectedId) : null;
  if (state.drag && state.drag.type === 'draw') {
    centerHtml = `<div class="center-kicker">松手新建弧段</div>
      <div class="center-clock" style="font-size:20px;">${fmtTime(state.drag.curStart)}–${fmtTime(state.drag.curEnd)}</div>
      <div class="center-meta">${Math.max(15, state.drag.curEnd - state.drag.curStart)} 分钟</div>`;
  } else if (selEvt) {
    centerHtml = `<div class="center-kicker" style="color:${selEvt.color};">已选中 · 拖白点调时</div>
      <div class="center-clock" style="font-size:19px;">${fmtTime(selEvt.start)}–${fmtTime(selEvt.end)}</div>
      <div class="center-next" style="background:${selEvt.color}22;color:${selEvt.color};">${selEvt.title}</div>
      <div class="center-meta">点空白处归位</div>`;
  } else if (state.scrubMinute != null) {
    const sm = state.scrubMinute;
    const hits = liveEvts.filter(e => sm >= e.start && sm <= e.end);
    centerHtml = `<div class="center-kicker">紫针巡航 · 点空白归位</div>
      <div class="center-clock" style="color:var(--brand-violet);">${fmtTime(sm)}</div>
      <div class="center-next" style="background:rgba(139,92,246,0.15);color:#7c3aed;">${hits.length ? (hits.length > 1 ? `${hits.length} 条并发重叠` : hits[0].title) : '此刻空闲 · 可新建'}</div>`;
  } else {
    const busyMin = liveEvts.reduce((acc, e) => acc + (e.end - e.start), 0);
    const freeH = Math.max(0, (1440 - busyMin) / 60).toFixed(1);
    const cur = liveEvts.find(e => state.nowMinute >= e.start && state.nowMinute < e.end && !e.done);
    const nxt = liveEvts.filter(e => e.start > state.nowMinute && !e.done).sort((a, b) => a.start - b.start)[0];
    if (state.centerMode === 'minimal') {
      centerHtml = `<div class="center-clock" style="font-size:35px;">${fmtTime(state.nowMinute)}</div>
        <div class="center-meta">点圆心切模式</div>`;
    } else if (state.centerMode === 'remain') {
      const target = cur ? cur.end : (state.data.shiftBlock && state.nowMinute < state.data.shiftBlock.end ? state.data.shiftBlock.end : (nxt ? nxt.start : 1440));
      const rem = Math.max(0, Math.round(target - state.nowMinute));
      const rh = Math.floor(rem / 60), rm = rem % 60;
      const lbl = cur ? `正在 · ${cur.title}` : (state.data.shiftBlock && state.nowMinute < state.data.shiftBlock.end ? '距下班还剩' : (nxt ? `距 ${nxt.title}` : '今日已完结'));
      centerHtml = `<div class="center-kicker" style="color:${skin.ink3};">${lbl}</div>
        <div class="center-clock" style="font-size:27px;">${rh > 0 ? `${rh}h${String(rm).padStart(2,'0')}m` : `${rm}m`}</div>
        <div class="center-meta">此刻 ${fmtTime(state.nowMinute)}</div>`;
    } else {
      let nextPill = `自由 ${freeH}h`;
      if (cur) nextPill = `进行中 · ${cur.title}`;
      else if (nxt) {
        const diff = Math.round(nxt.start - state.nowMinute);
        const dt = diff >= 60 ? `${Math.floor(diff/60)}h${diff%60 ? diff%60+'m' : ''}` : `${diff}m`;
        nextPill = `${dt}后 · ${nxt.title}`;
      }
      centerHtml = `<div class="center-clock">${fmtTime(state.nowMinute)}</div>
        <div class="center-next">${nextPill}</div>
        <div class="center-meta">${liveEvts.length} 段安排 · 自由 ${freeH}h</div>`;
    }
  }

  // Inspector or Legend bar
  let inspHtml = '';
  if (selEvt) {
    inspHtml = `<div class="insp-card lg-surface">
      <div class="insp-head">
        <span style="display:flex;align-items:center;gap:6px;"><i style="width:8px;height:8px;border-radius:50%;background:${selEvt.color};display:inline-block;"></i>${selEvt.title}</span>
        <span class="insp-time">${fmtTime(selEvt.start)}–${fmtTime(selEvt.end)}</span>
      </div>
      <div class="insp-actions">
        <button class="mini-btn" onclick="nudgeSelected(-30)">-30分</button>
        <button class="mini-btn" onclick="nudgeSelected(30)">+30分</button>
        <button class="mini-btn green" onclick="toggleDone('${selEvt.id}')">${selEvt.done ? '取消完成' : '✓ 完成'}</button>
        <button class="mini-btn danger" onclick="deleteEvent('${selEvt.id}')">删除</button>
        <button class="mini-btn accent" style="margin-left:auto;" onclick="clearSelection()">完成</button>
      </div>
    </div>`;
  } else if (state.scrubMinute != null) {
    const sm = snap(state.scrubMinute, 15);
    const hits = liveEvts.filter(e => state.scrubMinute >= e.start && state.scrubMinute <= e.end);
    const tipShowing = state.tipVisible && state.tipMode !== 'off';
    inspHtml = `<div class="insp-card lg-surface" style="padding:7px 11px;">
      <div class="insp-head">
        <span style="color:var(--brand-violet);">${tipShowing ? `已停在 ${fmtTime(state.scrubMinute)} · 点针尖浮窗快操作` : `指针停在 ${fmtTime(state.scrubMinute)}`}</span>
        <button class="mini-btn accent" style="padding:3px 10px;font-size:10px;" onclick="resetPointer()">回此刻</button>
      </div>
      ${!tipShowing ? `<div class="insp-actions">
        <button class="mini-btn coral" onclick="openQuickEventSheet(${sm}, ${Math.min(1440, sm + 60)})">＋ ${fmtTime(sm)} 新建</button>
        ${hits.length === 1 ? `<button class="mini-btn" onclick="selectEvent('${hits[0].id}')">编辑「${hits[0].title.slice(0,5)}」</button>` : ''}
        ${hits.length > 1 ? `<button class="mini-btn" onclick="openOverlapListPopover(${state.scrubMinute})">查看 ${hits.length} 条重叠</button>` : ''}
      </div>` : ''}
    </div>`;
  } else {
    const pills = state.scheme === 'A'
      ? [['泳道 1', skin.laneColors[0], 0], ['泳道 2（自动避让）', skin.laneColors[1], 1], ['泳道 3', skin.laneColors[2], 2]]
      : state.scheme === 'B'
      ? [['主日程环', skin.laneColors[0], 0], ['重叠副环', skin.laneColors[2], 1], ['习惯星轨', skin.laneColors[1], 2]]
      : [[state.cOverlapMode === 'thin' ? '宽主环（细线压缩 ≤6道）' : '宽主环（上限 3 道 +N）', skin.laneColors[0], 0], ['外圈习惯进度', skin.laneColors[1], 1]];
    inspHtml = `<div class="legend-row">${pills.map(([lbl, col, idx]) => {
      const act = state.focusedLane === idx;
      return `<button class="legend-pill lg-surface ${act ? 'active' : ''}" style="${act ? `background:${col};` : ''}" onclick="toggleFocusLane(${idx})">
        <span class="dot" style="background:${act ? '#fff' : col};"></span>${lbl}
      </button>`;
    }).join('')}</div>`;
  }

  const sorted = [...liveEvts].sort((a, b) => a.start - b.start);
  const evtListHtml = sorted.slice(0, 5).map(e => `
    <div class="evt-row ${e.id === state.selectedId ? 'selected' : ''} ${e.done ? 'done' : ''}" onclick="selectEvent('${e.id}')">
      <div class="evt-bar" style="background:${e.color};"></div>
      <div class="evt-meta">
        <div class="evt-name">${e.title}${e.spanTag ? `<span class="evt-tag">${e.spanTag}</span>` : ''}</div>
        <div class="evt-sub">${fmtTime(e.start)}–${fmtTime(e.end)} · ${((e.end - e.start) / 60).toFixed(1)}h</div>
      </div>
      <button class="evt-check" style="color:${e.color};background:${e.done ? e.color : 'transparent'};" onclick="event.stopPropagation();toggleDone('${e.id}')">
        <span style="color:#fff;">${e.done ? '✓' : ''}</span>
      </button>
    </div>
  `).join('') + (sorted.length > 5 ? `<div style="text-align:center;font-size:10px;color:var(--p-ink-3);padding-top:3px;">还有 ${sorted.length - 5} 条时间块 · 点表盘或向下展开</div>` : '');

  vp.innerHTML = `
    <div class="p-header">
      <div>
        <h2 class="p-date-title">12月6日 周日</h2>
        <div class="p-date-sub">${state.data.subLabel}</div>
      </div>
      <div class="top-pill-group lg-surface">
        <button class="top-icon-btn" title="日历视图" onclick="setActiveTab('calendar')">${uiIcon('list', 15)}</button>
        <button class="top-icon-btn" title="紧凑半浮卡新建" onclick="openQuickEventSheet(null, null)">${uiIcon('plus', 16)}</button>
      </div>
    </div>
    ${allDayHtml}
    <div class="dial-stage" id="dialStage">
      <button id="cornerTL" class="corner-slot tl ${cCls}" onclick="openReminderPopover(event)">${tlHtml}</button>
      <button id="cornerTR" class="corner-slot tr ${cCls}" onclick="openHabitPopover(event)">${trHtml}</button>
      <svg id="dialSvg" class="dial-svg" viewBox="0 0 344 344"></svg>
      <div id="dialCenter" class="dial-center">${centerHtml}</div>
      <div id="dialOverflowLayer"></div>
      <div id="needleTipPill" class="needle-tip-pill"></div>
      <button id="cornerBL" class="corner-slot bl ${cCls}" onclick="openMoodPopover(event)">${blHtml}</button>
      <button id="cornerBR" class="corner-slot br ${cCls}" onclick="openWorkPopover(event)">${brHtml}</button>
    </div>
    <div class="inspector-wrap">${inspHtml}</div>
    <div class="glass-card lg-surface">
      <div class="glass-card-head">
        <span class="glass-card-title">今日时间块（${sorted.length}）</span>
        <button class="mini-btn" style="padding:3px 9px;font-size:10px;" onclick="openQuickEventSheet(null, null)">＋ 新建</button>
      </div>
      <div class="evt-list">${evtListHtml}</div>
    </div>
  `;

  const svg = document.getElementById('dialSvg');
  const overflows = buildDialSVG(svg, state.scheme, { interactive: true, uid: 'main' });

  // Render interactive +N overflow glass badges outside ring clusters
  const ovLayer = document.getElementById('dialOverflowLayer');
  ovLayer.innerHTML = overflows.map(ov => {
    const p = polar(172, 172, 132, ov.mid);
    return `<button class="dial-overflow-badge" style="left:${(p.x / 344 * 100).toFixed(2)}%;top:${(p.y / 344 * 100).toFixed(2)}%;" onclick="event.stopPropagation();openOverlapListPopover(${Math.round(ov.mid)})">+${ov.count}</button>`;
  }).join('');

  // Render magnetic Needle-Tip Floating Quick-Add Glass Pill
  positionNeedleTipPill(liveEvts);
  bindDialInteractions(svg);
}

function positionNeedleTipPill(liveEvts) {
  const pill = document.getElementById('needleTipPill');
  const stage = document.getElementById('dialStage');
  if (!pill || !stage) return;
  if (state.scrubMinute == null || !state.tipVisible || state.tipMode === 'off') {
    pill.classList.remove('show');
    return;
  }
  const m = state.scrubMinute;
  const sm = snap(m, 15);
  const hits = liveEvts.filter(e => m >= e.start && m <= e.end);

  if (hits.length === 0) {
    pill.innerHTML = `
      <button class="ntp-main" onclick="event.stopPropagation();openQuickEventSheet(${sm}, ${Math.min(1440, sm + 60)})">
        <span>${fmtTime(sm)} 新建</span>
      </button>
      <button class="ntp-add" title="直接在此刻新建" onclick="event.stopPropagation();openQuickEventSheet(${sm}, ${Math.min(1440, sm + 60)})">${uiIcon('plus', 11, '#fff', 2.8)}</button>
    `;
  } else if (hits.length === 1) {
    pill.innerHTML = `
      <button class="ntp-main" onclick="event.stopPropagation();selectEvent('${hits[0].id}')">
        <i style="width:6px;height:6px;border-radius:50%;background:${hits[0].color};display:inline-block;"></i>
        <span>${hits[0].title.slice(0, 6)}</span>
      </button>
      <button class="ntp-add" title="在此叠加新建日程" onclick="event.stopPropagation();openQuickEventSheet(${sm}, ${Math.min(1440, sm + 60)})">${uiIcon('plus', 11, '#fff', 2.8)}</button>
    `;
  } else {
    pill.innerHTML = `
      <button class="ntp-main" onclick="event.stopPropagation();openOverlapListPopover(${m})">
        <span>${hits.length}条重叠 ▾</span>
      </button>
      <button class="ntp-add" title="在此叠加新建日程" onclick="event.stopPropagation();openQuickEventSheet(${sm}, ${Math.min(1440, sm + 60)})">${uiIcon('plus', 11, '#fff', 2.8)}</button>
    `;
  }

  pill.classList.add('show');
  // Measure & smartly place radially outside needle tip without clipping or covering the tip!
  const sw = stage.clientWidth || 332;
  const sh = stage.clientHeight || 332;
  const pw = pill.offsetWidth || 104;
  const ph = pill.offsetHeight || 29;
  const tipPt = polar(172, 172, 130, m);
  const tipX = (tipPt.x / 344) * sw;
  const tipY = (tipPt.y / 344) * sh;
  const anchor = polar(172, 172, 156, m);
  let x = (anchor.x / 344) * sw - pw / 2;
  let y = (anchor.y / 344) * sh - ph / 2;
  x = Math.max(4, Math.min(sw - pw - 4, x));
  y = Math.max(38, Math.min(sh - ph - 38, y));
  // If clamped horizontal edge pushes pill over the glowing needle tip, shift away vertically
  if (tipX >= x - 6 && tipX <= x + pw + 6 && tipY >= y - 6 && tipY <= y + ph + 6) {
    y = tipY >= sh / 2 ? Math.min(sh - ph - 36, tipY + 13) : Math.max(36, tipY - ph - 13);
  }
  pill.style.left = `${x.toFixed(1)}px`;
  pill.style.top = `${y.toFixed(1)}px`;
}

function bindDialInteractions(dialSvg) {
  const getSvgPt = (ev) => {
    const r = dialSvg.getBoundingClientRect();
    return { x: ((ev.clientX - r.left) / r.width) * 344, y: ((ev.clientY - r.top) / r.height) * 344 };
  };

  dialSvg.addEventListener('pointerdown', (ev) => {
    const pt = getSvgPt(ev);
    const dist = Math.hypot(pt.x - 172, pt.y - 172);
    const target = ev.target;
    const handle = target.getAttribute && target.getAttribute('data-handle');
    const arcId = target.getAttribute && target.getAttribute('data-arc-id');
    const isPtr = target.closest && target.closest('[data-pointer="true"]');

    if (handle && arcId) {
      const e = state.data.events.find(x => x.id === arcId);
      if (!e) return;
      state.drag = { type: handle, id: arcId, origStart: e.start, origEnd: e.end, curStart: e.start, curEnd: e.end, moved: false, sx: pt.x, sy: pt.y };
      dialSvg.setPointerCapture(ev.pointerId);
      return;
    }
    if (isPtr) {
      state.drag = { type: 'pointer', moved: false, sx: pt.x, sy: pt.y };
      dialSvg.setPointerCapture(ev.pointerId);
      return;
    }
    if (arcId) {
      const e = state.data.events.find(x => x.id === arcId);
      if (!e) return;
      state.drag = { type: 'move', id: arcId, origStart: e.start, origEnd: e.end, curStart: e.start, curEnd: e.end, startMin: pointToMinute(pt.x, pt.y, 172, 172), moved: false, sx: pt.x, sy: pt.y };
      dialSvg.setPointerCapture(ev.pointerId);
      return;
    }
    if (dist >= 58 && dist <= 132) {
      const sm = snap(pointToMinute(pt.x, pt.y, 172, 172), 15);
      state.drag = { type: 'draw-pending', startMin: sm, curStart: sm, curEnd: sm, moved: false, sx: pt.x, sy: pt.y };
      dialSvg.setPointerCapture(ev.pointerId);
    } else {
      handleBlankTap();
    }
  });

  dialSvg.addEventListener('pointermove', (ev) => {
    if (!state.drag) return;
    const pt = getSvgPt(ev);
    if (Math.hypot(pt.x - state.drag.sx, pt.y - state.drag.sy) > 5) state.drag.moved = true;
    if (!state.drag.moved) return;

    const curMin = pointToMinute(pt.x, pt.y, 172, 172);
    if (state.drag.type === 'pointer') {
      state.selectedId = null;
      state.scrubMinute = curMin;
      state.tipVisible = false;
      clearTimeout(pointerPauseTimer);
      if (state.tipMode === 'stop') {
        pointerPauseTimer = setTimeout(() => {
          if (state.scrubMinute != null && state.activeTab === 'today') {
            state.tipVisible = true;
            buildDialSVG(document.getElementById('dialSvg'), state.scheme, { interactive: true, uid: 'main' });
            positionNeedleTipPill(getLiveEvents());
          }
        }, 160);
      }
      renderTodayLiveOnly();
    } else if (state.drag.type === 'start') {
      state.drag.curStart = Math.max(0, Math.min(state.drag.origEnd - 15, snap(curMin, 15)));
      renderTodayLiveOnly();
    } else if (state.drag.type === 'end') {
      state.drag.curEnd = Math.min(1440, Math.max(state.drag.origStart + 15, snap(curMin, 15)));
      renderTodayLiveOnly();
    } else if (state.drag.type === 'move') {
      state.selectedId = state.drag.id;
      let delta = curMin - state.drag.startMin;
      if (delta > 720) delta -= 1440;
      if (delta < -720) delta += 1440;
      const dSnap = Math.round(delta / 15) * 15;
      const dur = state.drag.origEnd - state.drag.origStart;
      const ns = Math.max(0, Math.min(1440 - dur, state.drag.origStart + dSnap));
      state.drag.curStart = ns;
      state.drag.curEnd = ns + dur;
      renderTodayLiveOnly();
    } else if (state.drag.type === 'draw-pending' || state.drag.type === 'draw') {
      state.drag.type = 'draw';
      state.selectedId = null;
      state.scrubMinute = null;
      state.tipVisible = false;
      const m = snap(curMin, 15);
      state.drag.curStart = Math.min(state.drag.startMin, m);
      state.drag.curEnd = Math.max(state.drag.startMin + 15, m);
      renderTodayLiveOnly();
    }
  });

  dialSvg.addEventListener('pointerup', () => {
    if (!state.drag) return;
    const d = state.drag;
    state.drag = null;
    clearTimeout(pointerPauseTimer);

    if (!d.moved) {
      if (d.type === 'move') {
        state.scrubMinute = null;
        state.tipVisible = false;
        state.selectedId = (state.selectedId === d.id) ? null : d.id;
        renderAll();
      } else if (d.type === 'pointer') {
        if (state.scrubMinute != null) resetPointer();
        else {
          state.scrubMinute = Math.round(state.nowMinute);
          state.tipVisible = state.tipMode !== 'off';
          renderAll();
        }
      } else if (d.type === 'draw-pending') {
        handleBlankTap();
      }
      return;
    }

    if (d.type === 'pointer') {
      state.tipVisible = state.tipMode !== 'off';
      renderAll();
    } else if (d.type === 'start' || d.type === 'end' || d.type === 'move') {
      const e = state.data.events.find(x => x.id === d.id);
      if (e) {
        e.start = d.curStart;
        e.end = d.curEnd;
        showToast(`已调整「${e.title}」至 ${fmtTime(e.start)}–${fmtTime(e.end)}`);
      }
      renderAll();
    } else if (d.type === 'draw') {
      const s = d.curStart, e = Math.max(s + 30, d.curEnd);
      renderAll();
      openQuickEventSheet(s, Math.min(1440, e));
    }
  });

  dialSvg.addEventListener('pointercancel', () => {
    if (!state.drag) return;
    state.drag = null;
    clearTimeout(pointerPauseTimer);
    renderAll();
  });

  const centerEl = document.getElementById('dialCenter');
  if (centerEl) {
    centerEl.addEventListener('click', () => {
      if (state.scrubMinute != null || state.selectedId != null) {
        handleBlankTap();
        return;
      }
      const order = ['smart', 'remain', 'minimal'];
      const next = order[(order.indexOf(state.centerMode) + 1) % order.length];
      setCenterMode(next);
      showToast(`圆心切换：${next === 'smart' ? '智能下一件' : next === 'remain' ? '当前剩余' : '极简时钟'}`);
    });
  }
}

/* Lightweight update during active pointer dragging (keeps SVG DOM node alive so pointer capture persists!) */
function renderTodayLiveOnly() {
  const svg = document.getElementById('dialSvg');
  if (!svg) return;
  const liveEvts = getLiveEvents();
  buildDialSVG(svg, state.scheme, { interactive: true, uid: 'main' });
  const center = document.getElementById('dialCenter');
  if (center) {
    if (state.drag && state.drag.type === 'draw') {
      center.innerHTML = `<div class="center-kicker">松手新建弧段</div>
        <div class="center-clock" style="font-size:20px;">${fmtTime(state.drag.curStart)}–${fmtTime(state.drag.curEnd)}</div>
        <div class="center-meta">${Math.max(15, state.drag.curEnd - state.drag.curStart)} 分钟</div>`;
    } else if (state.scrubMinute != null) {
      const hits = liveEvts.filter(e => state.scrubMinute >= e.start && state.scrubMinute <= e.end);
      center.innerHTML = `<div class="center-kicker">停住弹出快捷新建</div>
        <div class="center-clock" style="color:var(--brand-violet);">${fmtTime(state.scrubMinute)}</div>
        <div class="center-next" style="background:rgba(139,92,246,0.15);color:#7c3aed;">${hits.length ? (hits.length > 1 ? `${hits.length} 条并发重叠` : hits[0].title) : '此刻空闲'}</div>`;
    } else if (state.selectedId) {
      const sel = liveEvts.find(e => e.id === state.selectedId);
      if (sel) {
        center.innerHTML = `<div class="center-kicker" style="color:${sel.color};">拖动调时中</div>
          <div class="center-clock" style="font-size:19px;">${fmtTime(sel.start)}–${fmtTime(sel.end)}</div>
          <div class="center-next" style="background:${sel.color}22;color:${sel.color};">${sel.title}</div>`;
      }
    }
  }
  positionNeedleTipPill(liveEvts);
}

/* ===== TAB 2: CALENDAR (De-cluttered Month Grid + Unified Reminders + Mini 24h Dial) ===== */
function renderCalendarTab(vp) {
  const isShift = state.data.shiftMode === 'shift';
  const shiftCycle = ['白', '白', '夜', '夜', '休', '休'];
  const shiftCols = { '白': '#2FA4FF', '夜': '#8B5CF6', '休': '#8a92a8' };
  const moodByDay = { 1: 'calm', 2: 'joy', 3: 'neutral', 4: 'calm', 5: 'joy', 6: state.data.mood };
  const remDays = new Set(state.data.reminders.map(r => r.dayNum || (6 + r.days)));

  // Dec 2026 starts on Tuesday (index 1 if Mon-first grid)
  const cells = [];
  cells.push({ day: 30, other: true });
  for (let d = 1; d <= 31; d++) cells.push({ day: d, other: false });
  while (cells.length < 35) cells.push({ day: cells.length - 31, other: true });

  const gridHtml = cells.map(c => {
    if (c.other) return `<div class="cal-cell other"><span class="cal-num">${c.day}</span></div>`;
    const isToday = c.day === 6;
    const isSel = c.day === state.calSelectedDay;
    const cyc = shiftCycle[(c.day - 1) % 6];
    const hasOt = !isShift && state.data.shiftMode === 'office' && (c.day === 3 || (c.day === 6 && state.data.overtime.todayHours > 0));
    const otTxt = c.day === 6 ? `+${state.data.overtime.todayHours}h` : '+1h';
    const tagHtml = state.calLayers.shift
      ? (isShift
          ? `<span class="cal-tag" style="color:${shiftCols[cyc]};background:${shiftCols[cyc]}1a;">${cyc}</span>`
          : (hasOt ? `<span class="cal-tag" style="color:#D97706;background:rgba(255,176,32,0.18);">${otTxt}</span>` : ''))
      : '';
    const dots = [];
    if (c.day === 6 || c.day % 3 === 0) dots.push('#2FA4FF');
    if (state.calLayers.habits && c.day <= 6) dots.push('#32D583');
    if (state.calLayers.mood && moodByDay[c.day]) dots.push(getMood(moodByDay[c.day]).color);
    const hasSpan = c.day >= 5 && c.day <= 7;
    const spanCls = c.day === 5 ? 'start' : (c.day === 7 ? 'end' : '');
    const hasRem = state.calLayers.reminders && remDays.has(c.day);

    return `<div class="cal-cell ${isToday ? 'today' : ''} ${isSel ? 'selected' : ''}" onclick="selectCalDay(${c.day})">
      ${hasRem ? `<span class="cal-rem-pin" title="临近提醒"></span>` : ''}
      <span class="cal-num">${c.day}</span>
      ${tagHtml}
      <span class="cal-dots">${dots.map(col => `<i style="background:${col};"></i>`).join('')}</span>
      ${hasSpan ? `<span class="cal-span-bar ${spanCls}"></span>` : ''}
    </div>`;
  }).join('');

  const selD = state.calSelectedDay;
  const selMood = moodByDay[selD];
  const dayRems = state.data.reminders.filter(r => (r.dayNum || (6 + r.days)) === selD);
  const dayEvents = selD === 6
    ? state.data.events
    : (selD === 7
        ? [{ id: 'ce1', title: '杭州出差返程', start: 540, end: 720, color: '#2FA4FF', done: false, spanTag: '第3/3天' }, { id: 'ce2', title: '差旅报销整理', start: 960, end: 1020, color: '#FF6F47', done: false }]
        : [{ id: 'ce3', title: '常规重点推进', start: 600, end: 720, color: '#2FA4FF', done: selD < 6 }, { id: 'ce4', title: '晚间运动', start: 1170, end: 1230, color: '#32D583', done: selD < 6 }]);

  const weekStripDays = [
    { d: 1, w: '二', dots: ['#2FA4FF'] }, { d: 2, w: '三', dots: ['#32D583'] },
    { d: 3, w: '四', dots: ['#2FA4FF','#FFB020'] }, { d: 4, w: '五', dots: ['#32D583'] },
    { d: 5, w: '六', dots: ['#2FA4FF'] }, { d: 6, w: '日', dots: ['#2FA4FF','#FF6F47','#32D583'] },
    { d: 7, w: '一', dots: ['#2FA4FF'] }
  ];
  const weekBlocks = [
    { col: 0, top: 26, h: 36, colHex: '#2FA4FF', title: '周例会' },
    { col: 1, top: 68, h: 40, colHex: '#32D583', title: '健身' },
    { col: 2, top: 34, h: 48, colHex: '#FF6F47', title: '评审' },
    { col: 4, top: 18, h: 52, colHex: '#2FA4FF', title: '出差' },
    { col: 5, top: 30, h: 38, colHex: '#2FA4FF', title: '周会' },
    { col: 5, top: 78, h: 42, colHex: '#FF6F47', title: '电话' },
    { col: 5, top: 138, h: 36, colHex: '#32D583', title: '训练' },
    { col: 6, top: 24, h: 44, colHex: '#2FA4FF', title: '返程' }
  ];

  vp.innerHTML = `
    <div class="p-header">
      <div>
        <h2 class="p-date-title">2026年 12月</h2>
        <div class="p-date-sub">${state.calViewMode === 'week' ? '七列时间轴周视图 · 左右滑翻周' : '无卡片全宽铺满 · 保留循环排班'}</div>
      </div>
      <div class="top-pill-group lg-surface">
        <button class="top-icon-btn ${state.calViewMode === 'week' ? 'active' : ''}" title="切换月/周视图" onclick="setCalViewMode(state.calViewMode==='month'?'week':'month')" style="font-size:11px;font-weight:850;">${state.calViewMode === 'month' ? '周' : '月'}</button>
        ${isShift ? `<button class="top-icon-btn" title="循环排班" onclick="openCycleGeneratorPopover()">${uiIcon('sparkle', 14)}</button>` : ''}
        ${state.calViewMode === 'month' ? `<button class="top-icon-btn" title="图层与批量" onclick="openCalendarLayersPopover()">${uiIcon('layers', 15)}</button>` : ''}
        <button class="top-icon-btn" title="回到今天" onclick="selectCalDay(6)" style="font-size:10.5px;font-weight:850;color:var(--brand-blue);">今</button>
      </div>
    </div>

    ${state.calViewMode === 'week' ? `
      <div class="cal-edge-strip">
        <div class="week-strip-row">
          <span class="ws-gutter"></span>
          ${weekStripDays.map(it => `
            <button class="ws-day ${it.d === 6 ? 'today' : ''} ${it.d === selD ? 'selected' : ''}" onclick="selectCalDay(${it.d})">
              <span class="ws-w">${it.w}</span>
              <span class="ws-n">${it.d}</span>
              <span class="cal-dots">${it.dots.map(c => `<i style="background:${c};"></i>`).join('')}</span>
            </button>
          `).join('')}
        </div>
        <div class="week-allday-row">
          <span class="ws-gutter" style="font-size:8.5px;color:var(--p-ink-3);">全天</span>
          <div style="grid-column:2 / span 7;display:grid;grid-template-columns:repeat(7,1fr);">
            <div style="grid-column:5 / span 3;background:rgba(47,164,255,0.18);color:#0c74c9;font-size:8.5px;font-weight:750;padding:2px 6px;border-radius:6px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">杭州出差 · 跨3天</div>
          </div>
        </div>
        <div class="week-timeline-wrap">
          <div class="wt-hours">${['08:00','10:00','12:00','14:00','16:00','18:00','20:00'].map(h => `<span>${h}</span>`).join('')}</div>
          <div class="wt-cols">
            ${[0,1,2,3,4,5,6].map(c => `<div class="wt-col ${c === 5 ? 'today-col' : ''}"></div>`).join('')}
            <div class="wt-now-line" style="top:180px;"><span>14:25</span></div>
            ${weekBlocks.map(b => `
              <div class="wt-block" style="left:calc(${b.col} * (100% / 7) + 2px);width:calc(100% / 7 - 4px);top:${b.top}px;height:${b.h}px;background:${b.colHex}24;border-left:2.5px solid ${b.colHex};color:${b.colHex};" onclick="openQuickEventSheet(600,660)">${b.title}</div>
            `).join('')}
          </div>
        </div>
      </div>
    ` : `
      <!-- 保持无卡片、全宽铺满的月历网格 -->
      <div class="cal-edge-bleed">
        <div class="cal-weekdays"><span>一</span><span>二</span><span>三</span><span>四</span><span>五</span><span>六</span><span>日</span></div>
        <div class="cal-grid">${gridHtml}</div>
        <div style="display:flex;align-items:center;justify-content:space-between;margin:8px 6px 10px;font-size:9.5px;color:var(--p-ink-3);">
          <span style="display:inline-flex;align-items:center;gap:4px;"><i style="width:12px;height:3.5px;border-radius:9px;background:#2FA4FF;display:inline-block;"></i>跨天日程（杭州出差 5–7日）</span>
          <span style="display:inline-flex;align-items:center;gap:4px;"><i style="width:5px;height:5px;border-radius:50%;background:#FF6F47;display:inline-block;"></i>N天后提醒</span>
        </div>
      </div>

    <div class="glass-card lg-surface">
      <div style="display:flex;align-items:center;gap:10px;margin-bottom:9px;">
        <svg id="calMiniDial" width="44" height="44" viewBox="0 0 344 344" style="flex-shrink:0;"></svg>
        <div style="flex:1;min-width:0;">
          <div style="font-size:13px;font-weight:800;">12月${selD}日 ${selD === 6 ? '· 今天' : (selD > 6 ? `· ${selD - 6}天后` : '· 已过')}</div>
          <div style="font-size:10px;color:var(--p-ink-3);">${dayEvents.length} 段日程${dayRems.length ? ` · ${dayRems.length} 条提醒` : ''}${selD >= 5 && selD <= 7 ? ' · 跨天出差' : ''}</div>
        </div>
        ${selMood ? `<button style="border:none;background:transparent;padding:0;cursor:pointer;" onclick="openMoodPopover()">${moodOrbSVG(selMood, 26, state.orbStyle)}</button>` : ''}
        <button class="mini-btn accent" style="padding:4px 9px;font-size:10px;" onclick="openQuickEventSheet(600, 660)">＋ 新建</button>
      </div>
      ${dayRems.map(r => `
        <div style="display:flex;align-items:center;gap:7px;padding:6px 9px;border-radius:11px;background:${r.color}16;color:${r.color};font-size:11px;font-weight:700;margin-bottom:6px;">
          ${uiIcon('bell', 12, 'currentColor', 2.2)}
          <span>提醒：${r.title}</span>
          <span style="margin-left:auto;font-size:9.5px;opacity:0.8;">${r.repeat}</span>
        </div>
      `).join('')}
      <div class="evt-list">
        ${dayEvents.slice(0, 3).map(e => `
          <div class="evt-row ${e.done ? 'done' : ''}" onclick="${selD === 6 ? `setActiveTab('today');selectEvent('${e.id}')` : `showToast('点选当天日程即可编辑')`}">
            <div class="evt-bar" style="background:${e.color};"></div>
            <div class="evt-meta">
              <div class="evt-name">${e.title}${e.spanTag ? `<span class="evt-tag">${e.spanTag}</span>` : ''}</div>
              <div class="evt-sub">${fmtTime(e.start)}–${fmtTime(e.end)}</div>
            </div>
          </div>
        `).join('')}
      </div>
    </div>

    <div class="glass-card lg-surface">
      <div class="glass-card-head">
        <span class="glass-card-title">临近提醒 &amp; 倒数（统一收口）</span>
        <button class="mini-btn" style="padding:2px 8px;font-size:10px;" onclick="openReminderPopover()">＋ 记提醒</button>
      </div>
      <div style="display:flex;flex-direction:column;gap:6px;">
        ${state.data.reminders.map(r => `
          <div class="mood-note-row" onclick="selectCalDay(${r.dayNum || (6 + r.days)})" style="cursor:pointer;">
            <span class="c-icon-badge" style="width:22px;height:22px;background:${r.color}1e;color:${r.color};">${uiIcon('bell', 11, 'currentColor', 2.2)}</span>
            <div style="flex:1;min-width:0;">
              <div style="font-size:11.5px;font-weight:700;">${r.title}</div>
              <div style="font-size:9.5px;color:var(--p-ink-3);">12月${r.dayNum || (6 + r.days)}日 · ${r.repeat}</div>
            </div>
            <span style="font-size:11px;font-weight:800;color:${r.color};">${r.days}天后</span>
          </div>
        `).join('')}
      </div>
    </div>
    `}
  `;

  if (state.calViewMode === 'month') {
    buildDialSVG(document.getElementById('calMiniDial'), 'A', { mini: true, uid: 'calmini', customEvents: dayEvents });
  }
}

/* ===== TAB 3: ACCUMULATE (Pure Native Glass Jar — De-cluttered!) ===== */
function getFilteredJarBalls() {
  return state.data.jarBalls.filter(b => {
    if (state.jarPeriod === 'month' && b.period !== 'month') return false;
    if (state.jarPeriod === 'year' && b.period === 'all') return false;
    if (state.jarScope === 'mood') return b.kind === 'mood';
    if (state.jarScope === 'habit') return b.kind === 'habit';
    if (state.jarScope.startsWith('habit:')) return b.kind === 'habit' && b.key === state.jarScope.slice(6);
    return true;
  });
}

function buildConcentricRingsSVG() {
  const habits = state.data.habits.slice(0, 4);
  const cx = 150, cy = 108;
  const radii = [82, 65, 48, 32];
  let out = '';
  let totalRatio = 0;
  habits.forEach((h, i) => {
    const meta = getHabitMeta(h.icon);
    const r = radii[i];
    const ratio = h.done ? 0.78 + (i % 2) * 0.12 : 0.56 + (i % 3) * 0.08;
    totalRatio += ratio;
    const daysDone = Math.round(ratio * 24);
    out += `<circle cx="${cx}" cy="${cy}" r="${r}" fill="none" stroke="${meta.color}" stroke-opacity="0.14" stroke-width="10"/>`;
    out += `<path d="${arcPath(cx, cy, r, 0, Math.round(ratio * 1400))}" fill="none" stroke="${meta.color}" stroke-width="10" stroke-linecap="round" opacity="0.92"/>`;
    const endP = polar(cx, cy, r, Math.round(ratio * 1400));
    out += `<circle cx="${endP.x.toFixed(1)}" cy="${endP.y.toFixed(1)}" r="2.8" fill="#fff" opacity="0.9"/>`;
    // Mini legend dot count unused inline, rendered cleanly below
    void daysDone;
  });
  const avg = Math.round((totalRatio / Math.max(1, habits.length)) * 100);
  out += `<text x="${cx}" y="${cy - 3}" text-anchor="middle" dominant-baseline="central" font-size="22" font-weight="850" fill="var(--p-ink)" font-family="ui-rounded,-apple-system,sans-serif">${avg}%</text>`;
  out += `<text x="${cx}" y="${cy + 14}" text-anchor="middle" font-size="8.5" font-weight="700" fill="var(--p-ink-3)">本月坚持度</text>`;
  return `<svg viewBox="0 0 300 216" style="width:100%;height:212px;display:block;">${out}</svg>`;
}

function renderAccumulateTab(vp, jarOpts = {}) {
  const periodLabel = state.jarPeriod === 'month' ? '2026年12月' : (state.jarPeriod === 'year' ? '2026 全年' : '全部累计');
  const balls = getFilteredJarBalls();
  const isIso = state.jarScope.startsWith('habit:');
  const isoKey = isIso ? state.jarScope.slice(6) : null;
  const approxR = Math.max(12, Math.min(26, Math.sqrt((316 * 226 * 0.49) / (Math.max(1, balls.length) * Math.PI))));
  const notes = state.showAllMoodNotes ? state.data.moodNotes : state.data.moodNotes.slice(0, 2);

  vp.innerHTML = `
    <!-- Single airy top header (replaces 3 stacked control rows!) -->
    <div class="p-header">
      <div style="display:flex;align-items:center;gap:8px;">
        <h2 class="p-date-title">积攒</h2>
        <button class="jar-period-btn lg-surface" onclick="openJarPeriodPopover()">
          <span>${periodLabel}</span>
          ${uiIcon('chevronD', 12)}
        </button>
      </div>
      <div class="top-pill-group lg-surface">
        <button class="top-icon-btn ${state.jarView === 'rings' ? 'active' : ''}" title="切换玻璃罐 / 同心习惯环" onclick="toggleJarView()">
          ${uiIcon(state.jarView === 'jar' ? 'rings' : 'jar', 15)}
        </button>
        <button class="top-icon-btn" title="添加自定义习惯" onclick="openAddHabitPopover()">
          ${uiIcon('plus', 16)}
        </button>
      </div>
    </div>

    <!-- Hero Stage: Pure Optical Native Glass Jar OR Concentric Rings -->
    ${state.jarView === 'jar' ? `
      <div class="jar-stage-wrap">
        <div class="jar-vessel" id="jarVessel" onclick="shakeJar()">
          <div class="jar-whisper-top">
            <span class="jar-count-pill">
              <strong>${balls.length}</strong>
              <span>颗${isIso ? ` · ${getHabitMeta(isoKey).label}` : (state.jarScope === 'mood' ? ' · 心情' : (state.jarScope === 'habit' ? ' · 习惯' : ' · 合并大罐'))}</span>
              <span style="font-size:9px;opacity:0.62;">Ø${Math.round(approxR * 2)}</span>
            </span>
            <button class="jar-shake-btn lg-surface" onclick="event.stopPropagation();shakeJar()">
              ${uiIcon('shake', 11)}摇一摇
            </button>
          </div>
          <div class="jar-ball-layer" id="jarBallLayer"></div>
          <div class="jar-glass-overlay"></div>
        </div>

        <div class="jar-scope-bar">
          ${isIso ? `
            <button class="mini-btn accent" onclick="setJarScope('all')">← 返回全部合并罐（当前：${getHabitMeta(isoKey).label}）</button>
          ` : `
            <div class="scope-seg lg-surface">
              <button class="${state.jarScope === 'all' ? 'active' : ''}" onclick="setJarScope('all')">全部</button>
              <button class="${state.jarScope === 'mood' ? 'active' : ''}" onclick="setJarScope('mood')">心情</button>
              <button class="${state.jarScope === 'habit' ? 'active' : ''}" onclick="setJarScope('habit')">习惯</button>
            </div>
          `}
          <button class="mini-btn lg-surface" style="padding:5px 11px;" onclick="openMoodPopover(event)">＋ 投心情</button>
        </div>
      </div>
    ` : `
      <div class="glass-card lg-surface" style="padding:10px 12px 12px;">
        <div class="glass-card-head" style="margin-bottom:2px;">
          <span class="glass-card-title">同心圆习惯环 · ${periodLabel}</span>
          <span class="glass-card-sub">外→内 4 项主力习惯</span>
        </div>
        ${buildConcentricRingsSVG()}
        <div class="legend-row" style="margin-top:4px;">
          ${state.data.habits.slice(0, 4).map(h => `<span class="legend-pill lg-surface" style="cursor:default;"><i class="dot" style="background:${getHabitMeta(h.icon).color};"></i>${h.name}</span>`).join('')}
        </div>
      </div>
    `}

    <!-- Quiet 2-column Liquid Glass Habit Tiles (Zero raw emojis!) -->
    <div style="display:flex;align-items:center;justify-content:space-between;margin:12px 2px 2px;">
      <span style="font-size:12px;font-weight:800;">今日习惯（点卡看单罐 · 点 + 掉球）</span>
      <span style="font-size:10px;color:var(--p-ink-3);">${state.data.habits.filter(h => h.done).length}/${state.data.habits.length}</span>
    </div>
    <div class="habit-grid-2">
      ${state.data.habits.map(h => {
        const meta = getHabitMeta(h.icon);
        const pct = Math.min(100, Math.round((h.val / Math.max(1, h.goal)) * 100));
        const iso = state.jarScope === `habit:${h.icon}`;
        return `<div class="habit-tile lg-surface ${iso ? 'isolated' : ''}" onclick="toggleIsolateHabit('${h.icon}')">
          <div class="ht-top">
            ${habitOrbSVG(h.icon, 30, state.orbStyle)}
            <button class="ht-plus" style="background:${meta.color};" title="记录 +${h.step}${h.unit}" onclick="event.stopPropagation();logHabitAndDrop('${h.id}')">
              ${h.done ? uiIcon('check', 12, '#fff', 2.8) : uiIcon('plus', 12, '#fff', 2.8)}
            </button>
          </div>
          <div>
            <div class="ht-name">${h.name}</div>
            <div class="ht-val">${h.val}/${h.goal} ${h.unit}</div>
          </div>
          <div class="ht-prog"><i style="width:${pct}%;background:${meta.color};"></i></div>
        </div>`;
      }).join('')}
    </div>

    <!-- Collapsible Mood Fragment Peek -->
    <div class="glass-card lg-surface" style="margin-top:10px;">
      <div class="glass-card-head">
        <span class="glass-card-title">情绪碎片（本月 ${state.data.moodNotes.length}）</span>
        <button class="mini-btn" style="padding:2px 8px;font-size:9.8px;" onclick="state.showAllMoodNotes=!state.showAllMoodNotes;renderPhone();">
          ${state.showAllMoodNotes ? '收起 ▴' : '展开 ▾'}
        </button>
      </div>
      <div style="display:flex;flex-direction:column;gap:6px;">
        ${notes.map(n => `
          <div class="mood-note-row">
            ${moodOrbSVG(n.mood, 24, state.orbStyle)}
            <span class="mood-note-text">${n.text}</span>
            <span class="mood-note-time">${n.time}</span>
          </div>
        `).join('')}
      </div>
    </div>
  `;

  if (state.jarView === 'jar') {
    const layer = document.getElementById('jarBallLayer');
    if (jarSim) jarSim.stop();
    jarSim = new window.CadenoJarPhysics.JarSim(layer);
    jarSim.sync(balls, state.orbStyle, {
      dropFresh: !!jarOpts.dropFresh,
      onTapBall: (it) => showToast(`${it.label}`)
    });
  } else if (jarSim) {
    jarSim.stop();
    jarSim = null;
  }
}

/* ===== TAB 4: INSIGHTS (3 Clean Scoped Lenses — No 7-Card Wall!) ===== */
function renderInsightsTab(vp) {
  const skin = getSkin();
  const isShift = state.data.shiftMode === 'shift';
  const ot = state.data.overtime;
  const doneH = state.data.habits.filter(h => h.done).length;
  const habitPct = Math.round(((doneH + 14) / (state.data.habits.length + 17)) * 100);
  const topMood = getMood(state.data.mood);

  let bodyHtml = '';
  if (state.insightsLens === 'overview') {
    // 1. Hero Rhythm Score Ring with embedded single conclusion
    // 2. 2x2 KPI tiles
    // 3. Minimal Annual Heatmap
    const hmCells = [];
    for (let i = 0; i < 80; i++) {
      const lvl = ((i * 17 + 5) % 5);
      const ops = [0.08, 0.24, 0.44, 0.68, 0.94];
      const col = i % 7 === 0 ? '#2FA4FF' : '#32D583';
      hmCells.push(`<span class="hm-cell" style="background:${col};opacity:${ops[lvl]};"></span>`);
    }
    bodyHtml = `
      <div class="glass-card lg-surface" style="padding:14px;">
        <div style="display:flex;align-items:center;gap:14px;">
          <svg width="96" height="96" viewBox="0 0 110 110" style="flex-shrink:0;">
            <circle cx="55" cy="55" r="46" fill="none" stroke="${skin.laneColors[0]}" stroke-opacity="0.16" stroke-width="7"/>
            <path d="${arcPath(55, 55, 46, 0, 1260)}" fill="none" stroke="${skin.laneColors[0]}" stroke-width="7" stroke-linecap="round"/>
            <circle cx="55" cy="55" r="36" fill="none" stroke="${skin.laneColors[1]}" stroke-opacity="0.16" stroke-width="7"/>
            <path d="${arcPath(55, 55, 36, 0, 1140)}" fill="none" stroke="${skin.laneColors[1]}" stroke-width="7" stroke-linecap="round"/>
            <circle cx="55" cy="55" r="26" fill="none" stroke="${skin.laneColors[2]}" stroke-opacity="0.16" stroke-width="7"/>
            <path d="${arcPath(55, 55, 26, 0, 1210)}" fill="none" stroke="${skin.laneColors[2]}" stroke-width="7" stroke-linecap="round"/>
            <text x="55" y="53" text-anchor="middle" dominant-baseline="central" font-size="20" font-weight="850" fill="${skin.ink}" font-family="ui-rounded,-apple-system,sans-serif">86</text>
            <text x="55" y="66" text-anchor="middle" font-size="7.2" font-weight="700" fill="${skin.ink3}">节律分</text>
          </svg>
          <div style="flex:1;min-width:0;">
            <div style="font-size:10.5px;font-weight:750;color:#0e8a4f;">较上月 +4 分 · 状态稳健</div>
            <div style="font-size:14px;font-weight:800;margin:2px 0 6px;">生活节律总览</div>
            <div style="display:flex;flex-wrap:wrap;gap:6px;font-size:9.8px;color:var(--p-ink-2);font-weight:650;">
              <span><b style="color:${skin.laneColors[0]};">●</b> 日程 88</span>
              <span><b style="color:${skin.laneColors[1]};">●</b> 习惯 ${habitPct}</span>
              <span><b style="color:${skin.laneColors[2]};">●</b> 情绪 84</span>
            </div>
          </div>
        </div>
        <div style="margin-top:11px;padding:8px 10px;border-radius:12px;background:rgba(139,92,246,0.08);font-size:11px;color:var(--p-ink-2);display:flex;align-items:flex-start;gap:7px;">
          <span style="color:var(--brand-violet);margin-top:1px;">${uiIcon('sparkle', 13, 'currentColor', 2)}</span>
          <span><b>核心结论：</b>你完成「力量训练/阅读」的日子里，次日投入「开心/平静」琉璃球的比例高出 <b>34%</b>。</span>
        </div>
      </div>

      <div class="kpi-grid-2">
        <div class="kpi-tile lg-surface" onclick="setInsightsLens('work')" style="cursor:pointer;">
          <span class="kpi-lbl">${isShift ? '本月计划工时' : (ot.mode === 'leave' ? '可兑换调休' : '预计加班费')}</span>
          <span class="kpi-val" style="color:${isShift ? '#2FA4FF' : '#D97706'};">${isShift ? '176h' : (ot.mode === 'leave' ? `${ot.monthHours}h` : `¥${Math.round(ot.monthHours * ot.hourlyRate)}`)}</span>
          <span class="kpi-sub">${isShift ? '出勤 18 天 · 倒班' : `今日 +${ot.todayHours}h · 点看台账`}</span>
        </div>
        <div class="kpi-tile lg-surface" onclick="setActiveTab('accumulate')" style="cursor:pointer;">
          <span class="kpi-lbl">习惯达成率</span>
          <span class="kpi-val" style="color:#16A34A;">${habitPct}%</span>
          <span class="kpi-sub">连续打卡 11 天</span>
        </div>
        <div class="kpi-tile lg-surface" onclick="setInsightsLens('mood')" style="cursor:pointer;">
          <span class="kpi-lbl">本月主导情绪</span>
          <div style="display:flex;align-items:center;gap:7px;margin-top:2px;">
            ${moodOrbSVG(topMood.id, 26, state.orbStyle)}
            <span class="kpi-val" style="font-size:17px;">${topMood.short} 42%</span>
          </div>
          <span class="kpi-sub">共积攒 ${state.data.jarBalls.filter(b => b.kind === 'mood' && b.period === 'month').length} 颗</span>
        </div>
        <div class="kpi-tile lg-surface">
          <span class="kpi-lbl">日均专注/运动</span>
          <span class="kpi-val" style="color:var(--brand-violet);">1.8h</span>
          <span class="kpi-sub">高于 72% 同画像周</span>
        </div>
      </div>

      <div class="glass-card lg-surface">
        <div class="glass-card-head">
          <span class="glass-card-title">活跃热力图（近 16 周）</span>
          <span class="glass-card-sub">蓝=日程 · 绿=习惯</span>
        </div>
        <div class="heatmap-grid">${hmCells.join('')}</div>
      </div>
    `;
  } else if (state.insightsLens === 'work') {
    const bars = isShift ? [44, 48, 40, 44] : [1.0, 2.0, 0, ot.todayHours];
    const maxB = Math.max(...bars, 2.5);
    bodyHtml = `
      <div class="glass-card lg-surface">
        <div class="glass-card-head">
          <div>
            <div class="glass-card-title">${isShift ? '四班二运转 · 工时核算' : '5×8 轻记加班台账'}</div>
            <div class="glass-card-sub">${isShift ? '12月 · 综合工时制' : '常规 9–18 点免打卡，仅核算额外加班'}</div>
          </div>
          ${!isShift ? `<button class="mini-btn accent" onclick="setOtModeInInsights()">${ot.mode === 'leave' ? '切：加班费' : '切：换调休'}</button>` : ''}
        </div>
        <div class="kpi-grid-2" style="margin-bottom:0;">
          <div class="kpi-tile" style="background:var(--p-inset);border:1px solid var(--p-glass-edge);">
            <span class="kpi-lbl">${isShift ? '计划工时' : '本月累计加班'}</span>
            <span class="kpi-val" style="color:#2FA4FF;">${isShift ? '176.0h' : `${ot.monthHours}h`}</span>
          </div>
          <div class="kpi-tile" style="background:var(--p-inset);border:1px solid var(--p-glass-edge);">
            <span class="kpi-lbl">${isShift ? '超出基本工时' : (ot.mode === 'leave' ? '折算调休天数' : '折算加班费')}</span>
            <span class="kpi-val" style="color:#D97706;">${isShift ? '+8.0h' : (ot.mode === 'leave' ? `${(ot.monthHours / 8).toFixed(2)}天` : `¥${Math.round(ot.monthHours * ot.hourlyRate)}`)}</span>
          </div>
        </div>
      </div>

      <div class="glass-card lg-surface">
        <div class="glass-card-head">
          <span class="glass-card-title">${isShift ? '四周出勤工时分布' : '本月每周加班时长（h）'}</span>
          <span class="glass-card-sub">时薪基准 ¥${ot.hourlyRate || 85}</span>
        </div>
        <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:10px;align-items:end;height:112px;padding:8px 6px 2px;">
          ${bars.map((v, i) => `
            <div style="display:flex;flex-direction:column;align-items:center;gap:4px;height:100%;justify-content:flex-end;">
              <span style="font-size:9.5px;font-weight:750;color:var(--p-ink-2);">${v}h</span>
              <div style="width:28px;height:${Math.max(8, (v / maxB) * 68)}px;border-radius:9px;background:${isShift ? 'linear-gradient(180deg,#2FA4FF,#1D7ED6)' : 'linear-gradient(180deg,#FFB020,#E07A00)'};opacity:${v === 0 ? 0.25 : 0.92};"></div>
              <span style="font-size:9.5px;color:var(--p-ink-3);">第${i + 1}周</span>
            </div>
          `).join('')}
        </div>
      </div>

      <div class="glass-card lg-surface" style="display:flex;align-items:center;justify-content:space-between;cursor:pointer;" onclick="showToast('Tier 3 独立页 Push：完整工时明细与导出 CSV')">
        <div>
          <div style="font-size:12.5px;font-weight:750;">进入完整工时 &amp; 加班费报表</div>
          <div style="font-size:10px;color:var(--p-ink-3);">保留原 StatsScreen 全部逐日明细核算</div>
        </div>
        ${uiIcon('chevronR', 16, 'var(--p-ink-3)', 2.2)}
      </div>
    `;
  } else {
    // Lens 3: Mood & Habits (Proportional redesigned glass mood orbs + stacked wave + milestones)
    bodyHtml = `
      <div class="glass-card lg-surface">
        <div class="glass-card-head">
          <span class="glass-card-title">情绪占比琉璃气泡</span>
          <span class="glass-card-sub">随全局球体风格联动</span>
        </div>
        <div style="display:flex;align-items:center;justify-content:space-around;padding:8px 2px 4px;">
          <div style="display:flex;flex-direction:column;align-items:center;gap:4px;">
            ${moodOrbSVG('calm', 58, state.orbStyle)}
            <span style="font-size:10px;font-weight:750;">平静 42%</span>
          </div>
          <div style="display:flex;flex-direction:column;align-items:center;gap:4px;">
            ${moodOrbSVG('joy', 46, state.orbStyle)}
            <span style="font-size:10px;font-weight:750;">开心 28%</span>
          </div>
          <div style="display:flex;flex-direction:column;align-items:center;gap:4px;">
            ${moodOrbSVG('neutral', 36, state.orbStyle)}
            <span style="font-size:10px;font-weight:750;">平常 17%</span>
          </div>
          <div style="display:flex;flex-direction:column;align-items:center;gap:4px;">
            ${moodOrbSVG('tired', 28, state.orbStyle)}
            <span style="font-size:10px;font-weight:750;">疲惫 13%</span>
          </div>
        </div>
      </div>

      <div class="glass-card lg-surface">
        <div class="glass-card-head">
          <span class="glass-card-title">周度专注 &amp; 运动波浪</span>
          <span class="glass-card-sub">单位：小时 / 天</span>
        </div>
        <svg viewBox="0 0 300 92" style="width:100%;height:92px;display:block;">
          <defs>
            <linearGradient id="wvBlue" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="#2FA4FF" stop-opacity="0.42"/><stop offset="100%" stop-color="#2FA4FF" stop-opacity="0.03"/></linearGradient>
            <linearGradient id="wvGreen" x1="0" y1="0" x2="0" y2="1"><stop offset="0%" stop-color="#32D583" stop-opacity="0.45"/><stop offset="100%" stop-color="#32D583" stop-opacity="0.03"/></linearGradient>
          </defs>
          <path d="M10 68 C45 48, 65 26, 100 34 C135 42, 165 18, 200 28 C235 38, 260 22, 290 30 L290 78 L10 78 Z" fill="url(#wvBlue)"/>
          <path d="M10 68 C45 48, 65 26, 100 34 C135 42, 165 18, 200 28 C235 38, 260 22, 290 30" fill="none" stroke="#2FA4FF" stroke-width="2.4" stroke-linecap="round"/>
          <path d="M10 72 C50 62, 75 48, 110 56 C145 64, 175 42, 210 49 C245 56, 265 44, 290 48 L290 78 L10 78 Z" fill="url(#wvGreen)"/>
          <path d="M10 72 C50 62, 75 48, 110 56 C145 64, 175 42, 210 49 C245 56, 265 44, 290 48" fill="none" stroke="#32D583" stroke-width="2.4" stroke-linecap="round"/>
          ${['一','二','三','四','五','六','日'].map((d, i) => `<text x="${14 + i * 45}" y="89" text-anchor="middle" font-size="8.5" fill="${skin.ink3}" font-weight="650">${d}</text>`).join('')}
        </svg>
      </div>

      <div class="glass-card lg-surface">
        <div class="glass-card-head">
          <span class="glass-card-title">人生里程碑</span>
          <button class="mini-btn" style="padding:2px 8px;font-size:10px;" onclick="showToast('点击弹出紧凑半浮卡记录里程碑')">＋ 记一条</button>
        </div>
        ${state.data.milestones.map((m, idx) => `
          <div class="milestone-item">
            <div class="ms-rail">
              <span class="ms-dot" style="background:${m.color};"></span>
              ${idx < state.data.milestones.length - 1 ? `<span class="ms-line"></span>` : ''}
            </div>
            <div style="flex:1;padding-bottom:6px;">
              <div style="font-size:11.8px;font-weight:750;">${m.title}</div>
              <div style="font-size:9.8px;color:var(--p-ink-3);">${m.date}</div>
            </div>
          </div>
        `).join('')}
      </div>
    `;
  }

  vp.innerHTML = `
    <div class="p-header">
      <div style="display:flex;align-items:center;gap:6px;">
        <button class="top-icon-btn lg-surface" onclick="shiftInsightsMonth(-1)">${uiIcon('chevronL', 14)}</button>
        <h2 class="p-date-title" style="font-size:18px;">2026年${state.insightsMonth}月</h2>
        <button class="top-icon-btn lg-surface" onclick="shiftInsightsMonth(1)">${uiIcon('chevronR', 14)}</button>
      </div>
      <button class="top-icon-btn lg-surface" title="生成分享海报" onclick="openSharePosterPopover()">${uiIcon('share', 15)}</button>
    </div>

    <div class="lens-bar lg-surface">
      <button class="lens-btn ${state.insightsLens === 'overview' ? 'active' : ''}" onclick="setInsightsLens('overview')">总览</button>
      <button class="lens-btn ${state.insightsLens === 'work' ? 'active' : ''}" onclick="setInsightsLens('work')">工时加班</button>
      <button class="lens-btn ${state.insightsLens === 'mood' ? 'active' : ''}" onclick="setInsightsLens('mood')">习惯情绪</button>
    </div>

    ${bodyHtml}
  `;
}

/* ===== TAB 5: SETTINGS ===== */
function renderSettingsTab(vp) {
  const skin = getSkin();
  const isShift = state.data.shiftMode === 'shift';
  const matLabel = { liquid: '液态玻璃', frost: '柔和磨砂', pure: '纯净轻白' }[state.cardMaterial];
  const orbLabel = { glass: '琉璃微颜', clay: '丝绒潮玩', minimal: '极简色珠' }[state.orbStyle];
  const personaLabel = { office: '5×8 上班族', shift: '四班二运转', student: '大学生', stress: '压测模式' }[state.persona];

  vp.innerHTML = `
    <div class="p-header">
      <h2 class="p-date-title">设置</h2>
      <span class="mini-btn" style="background:linear-gradient(90deg,#8B5CF6,#2FA4FF);color:#fff;border:none;font-size:9.8px;">Cadeno 2.0</span>
    </div>

    <!-- Flagship Dial & Skin Studio Card -->
    <div class="glass-card lg-surface" style="background:linear-gradient(135deg,rgba(139,92,246,0.14),rgba(47,164,255,0.12));cursor:pointer;" onclick="cycleSchemeFromSettings()">
      <div style="display:flex;align-items:center;gap:11px;">
        <svg id="setMiniDial" width="46" height="46" viewBox="0 0 344 344" style="flex-shrink:0;"></svg>
        <div style="flex:1;min-width:0;">
          <div style="font-size:13px;font-weight:800;">24h 表盘与皮肤工坊</div>
          <div style="font-size:10.5px;color:var(--p-ink-2);margin-top:2px;">当前：方案 ${state.scheme} · ${skin.name}</div>
          <div style="font-size:9.5px;color:var(--brand-violet);font-weight:700;margin-top:2px;">点此快速轮换 A / B / C 架构 →</div>
        </div>
      </div>
    </div>

    <div class="set-group-lbl">外观与资产</div>
    <div class="set-list lg-surface">
      <div class="set-row" onclick="cycleOrbStyle()">
        <span class="set-ico" style="background:#FFB020;">${uiIcon('sparkle', 13, '#fff')}</span>
        <span>心情 &amp; 习惯球风格</span>
        <span class="set-val">${orbLabel}${uiIcon('chevronR', 12)}</span>
      </div>
      <div class="set-row" onclick="cycleCardMaterial()">
        <span class="set-ico" style="background:#8B5CF6;">${uiIcon('palette', 13, '#fff')}</span>
        <span>卡片玻璃材质</span>
        <span class="set-val">${matLabel}${uiIcon('chevronR', 12)}</span>
      </div>
      <div class="set-row" onclick="cycleSkin()">
        <span class="set-ico" style="background:#2FA4FF;">${uiIcon('rings', 13, '#fff')}</span>
        <span>表盘皮肤商店（Pro）</span>
        <span class="set-val">${skin.name}${uiIcon('chevronR', 12)}</span>
      </div>
    </div>

    <div class="set-group-lbl">作息、排班与加班</div>
    <div class="set-list lg-surface">
      <div class="set-row" onclick="cyclePersona()">
        <span class="set-ico" style="background:#32D583;">${uiIcon('grid', 13, '#fff')}</span>
        <span>场景预设（模块商店）</span>
        <span class="set-val">${personaLabel}${uiIcon('chevronR', 12)}</span>
      </div>
      <div class="set-row" onclick="toggleShiftModeFromSettings()">
        <span class="set-ico" style="background:#2FA4FF;">${uiIcon('repeat', 13, '#fff')}</span>
        <span>倒班排班功能</span>
        <span class="ios-switch ${isShift ? 'on' : ''}"></span>
      </div>
      ${!isShift ? `
      <div class="set-row" onclick="setOtModeInInsights();renderPhone();">
        <span class="set-ico" style="background:#F59E0B;">${uiIcon('bolt', 13, '#fff')}</span>
        <span>5×8 加班默认换算</span>
        <span class="set-val">${state.data.overtime.mode === 'leave' ? '换调休' : '算加班费'}${uiIcon('chevronR', 12)}</span>
      </div>` : ''}
      <div class="set-row" onclick="openReminderPopover()">
        <span class="set-ico" style="background:#FF6F47;">${uiIcon('bell', 13, '#fff')}</span>
        <span>统一提醒与提前量</span>
        <span class="set-val">${state.data.reminders.length} 条临近${uiIcon('chevronR', 12)}</span>
      </div>
    </div>

    <div class="set-group-lbl">数据与同步</div>
    <div class="set-list lg-surface">
      <div class="set-row" onclick="showToast('iCloud 已实时同步 · 支持本地 JSON 导出')">
        <span class="set-ico" style="background:#14B8A6;">${uiIcon('cloud', 14, '#fff')}</span>
        <span>iCloud 同步与备份恢复</span>
        <span class="set-val">正常${uiIcon('chevronR', 12)}</span>
      </div>
    </div>
  `;

  buildDialSVG(document.getElementById('setMiniDial'), state.scheme, { mini: true, uid: 'setmini' });
}

/* ===== Master Phone Renderer ===== */
function renderPhone(opts = {}) {
  syncPhoneTheme();
  renderTabbar();
  renderTabAuditCard();
  const vp = document.getElementById('phoneViewport');
  if (state.activeTab !== 'accumulate' && jarSim) {
    jarSim.stop();
    jarSim = null;
  }
  if (state.activeTab === 'today') renderTodayTab(vp);
  else if (state.activeTab === 'calendar') renderCalendarTab(vp);
  else if (state.activeTab === 'accumulate') renderAccumulateTab(vp, opts);
  else if (state.activeTab === 'insights') renderInsightsTab(vp);
  else renderSettingsTab(vp);
}

/* ===== Below-the-fold Dynamic Showcases ===== */
function renderAssetShowcases() {
  const styles = [
    { key: 'legacy', title: '旧版 · 粗白线贴纸', badge: '已淘汰', desc: '粗硬纯白线条、无光学底光、比例偏挤，被你点名不好看。', isLegacy: true },
    { key: 'glass', title: '清透琉璃微颜', badge: '默认推荐', desc: '苹果液态玻璃弹珠质感 + 底部焦散光 + 柔和深色微表情与微腮红，耐看不廉价。' },
    { key: 'clay', title: '丝绒柔光潮玩', badge: '温柔治愈', desc: '缎面柔雾 3D 球体 + 底部环境反光，亲和力强，适合偏好温暖手账感的用户。' },
    { key: 'minimal', title: '极简情绪色珠', badge: '克制高级', desc: 'How We Feel 灵感：去掉卡通五官，用细腻抽象几何符号表达 5 种情绪。' }
  ];

  document.getElementById('moodAuditGrid').innerHTML = styles.map(s => `
    <div class="asset-style-card ${s.isLegacy ? 'legacy' : ''} ${state.orbStyle === s.key ? 'active' : ''}">
      <div style="display:flex;align-items:center;justify-content:space-between;gap:6px;">
        <strong style="font-size:13.5px;">${s.title}</strong>
        <span class="choice-badge ${s.isLegacy ? '' : (s.key === 'clay' ? 'green' : (s.key === 'minimal' ? 'blue' : ''))}" style="${s.isLegacy ? 'background:#9ca3af;' : ''}">${s.badge}</span>
      </div>
      <div class="orb-strip">
        ${MOODS.map(m => `
          <div style="display:flex;flex-direction:column;align-items:center;gap:4px;">
            ${moodOrbSVG(m.id, 42, s.key)}
            <span style="font-size:10px;font-weight:700;color:var(--ink-2);">${m.short}</span>
          </div>
        `).join('')}
      </div>
      <div style="font-size:11.5px;color:var(--ink-2);line-height:1.45;">${s.desc}</div>
      ${s.isLegacy
        ? `<span style="font-size:11px;color:var(--ink-3);margin-top:auto;">仅作前后对比参考</span>`
        : `<button class="ctrl-pill ${state.orbStyle === s.key ? 'violet active' : 'action'}" style="margin-top:auto;justify-content:center;" onclick="setOrbStyle('${s.key}')">${state.orbStyle === s.key ? '✓ 全站正在使用' : '套用到上方 5 页'}</button>`
      }
    </div>
  `).join('');

  document.getElementById('habitShowcaseGrid').innerHTML = Object.entries(HABIT_CATALOG).map(([key, meta]) => `
    <div class="habit-demo-item">
      ${habitOrbSVG(key, 48, state.orbStyle)}
      <span>${meta.label}</span>
    </div>
  `).join('');

  const t1 = document.getElementById('tier1Preview');
  if (t1) {
    t1.innerHTML = `<div style="display:flex;gap:7px;padding:8px 13px;border-radius:999px;background:rgba(255,255,255,0.92);box-shadow:0 8px 20px rgba(0,0,0,0.08);border:1px solid #fff;">
      ${MOODS.map(m => moodOrbSVG(m.id, 28, state.orbStyle)).join('')}
    </div>`;
  }
}

function renderCompareCards() {
  const skin = getSkin();
  document.getElementById('schemeRationale').innerHTML = SCHEME_META[state.scheme].rationale;
  document.getElementById('compareGrid').innerHTML = ['A', 'B', 'C'].map(k => {
    const m = SCHEME_META[k];
    const act = state.scheme === k;
    return `<div class="cmp-card ${act ? 'active' : ''}">
      <div style="display:flex;align-items:center;justify-content:space-between;gap:8px;">
        <strong style="font-size:14.5px;">${m.title}</strong>
        <span class="choice-badge ${m.badgeClass}">${m.tag}</span>
      </div>
      <div class="cmp-dial-box" style="background:${skin.canvas};">
        <svg id="cmpSvg-${k}" width="184" height="184" viewBox="0 0 344 344"></svg>
      </div>
      <div style="display:flex;flex-direction:column;gap:5px;">
        ${m.scores.map(([lbl, val]) => `
          <div class="score-row">
            <span>${lbl}</span>
            <div class="score-track"><div class="score-fill" style="width:${val}%;background:${m.barColor};"></div></div>
            <strong style="text-align:right;font-variant-numeric:tabular-nums;">${val}</strong>
          </div>
        `).join('')}
      </div>
      <button class="ctrl-pill ${act ? 'violet active' : 'action'}" style="margin-top:6px;justify-content:center;" onclick="scrollAndRun(() => setScheme('${k}', true))">
        ${act ? '✓ 正在上方手机试玩' : '载入上方手机试玩'}
      </button>
    </div>`;
  }).join('');
  ['A', 'B', 'C'].forEach(k => buildDialSVG(document.getElementById(`cmpSvg-${k}`), k, { interactive: false, uid: `cmp-${k}` }));
}

function renderAll(opts = {}) {
  renderPhone(opts);
  renderAssetShowcases();
  renderCompareCards();
}

/* ===== In-Phone Tier 1 Popovers & Tier 2 Compact Sheet ===== */
function openOverlay(html, isPopover = true) {
  if (!isPopover) {
    const t = document.getElementById('phoneToast');
    if (t) t.classList.remove('show');
  }
  const bd = document.getElementById('phoneBackdrop');
  bd.className = `phone-backdrop open ${isPopover ? 'popover-mode' : ''}`;
  document.getElementById('phoneOverlayContent').innerHTML = html;
}
function closeOverlay(ev) {
  if (ev && ev.target && ev.target.closest && ev.target.closest('.inphone-popover, .inphone-compact-sheet')) return;
  document.getElementById('phoneBackdrop').classList.remove('open');
}

function openMoodPopover(ev) {
  if (ev) ev.stopPropagation();
  openOverlay(`
    <div class="inphone-popover" style="margin-top:310px;">
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:4px;">
        <strong style="font-size:13px;">原地投一颗心情琉璃球</strong>
        <span style="font-size:10px;opacity:0.6;">Tier 1 气泡 · 同步入罐</span>
      </div>
      <div class="mood-picker-row">
        ${MOODS.map(m => `
          <button class="mood-pick-btn ${state.data.mood === m.id ? 'active' : ''}" onclick="pickMood('${m.id}')">
            ${moodOrbSVG(m.id, 40, state.orbStyle)}
            <span>${m.short}</span>
          </button>
        `).join('')}
      </div>
    </div>
  `, true);
}
function pickMood(id) {
  const m = getMood(id);
  state.data.mood = id;
  state.data.jarBalls.push({ id: `jb-m-${Date.now()}`, kind: 'mood', key: id, label: `${m.name} · 刚刚`, period: 'month', isNew: true });
  state.data.moodNotes.unshift({ mood: id, text: `此刻感觉「${m.name}」`, time: `今天 ${fmtTime(state.nowMinute)}` });
  closeOverlay();
  renderPhone();
  showToast(`已投入「${m.short}」琉璃球到积攒大罐`);
}

function openHabitPopover(ev) {
  if (ev) ev.stopPropagation();
  openOverlay(`
    <div class="inphone-popover" style="margin-top:114px;">
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;">
        <strong style="font-size:13px;">今日习惯快捷打卡</strong>
        <span style="font-size:10px;opacity:0.6;">点一下同步掉球入罐</span>
      </div>
      <div style="display:flex;flex-direction:column;gap:6px;">
        ${state.data.habits.map(h => `
          <div style="display:flex;align-items:center;gap:9px;padding:6px 9px;border-radius:13px;background:var(--p-card);">
            ${habitOrbSVG(h.icon, 28, state.orbStyle)}
            <div style="flex:1;min-width:0;">
              <div style="font-size:12px;font-weight:750;">${h.name}</div>
              <div style="font-size:10px;opacity:0.65;">${h.val}/${h.goal} ${h.unit}</div>
            </div>
            <button class="mini-btn ${h.done ? 'green' : 'accent'}" onclick="logHabitAndDrop('${h.id}', true)">
              ${h.done ? '✓ 已达成' : `+${h.step}${h.unit}`}
            </button>
          </div>
        `).join('')}
      </div>
    </div>
  `, true);
}

function logHabitAndDrop(id, reopenPopover = false) {
  const h = state.data.habits.find(x => x.id === id);
  if (!h) return;
  if (h.goal === 1) {
    h.done = !h.done;
    h.val = h.done ? 1 : 0;
  } else {
    h.val = Math.min(h.goal + h.step * 3, h.val + h.step);
    h.done = h.val >= h.goal;
  }
  state.data.jarBalls.push({
    id: `jb-h-${Date.now()}-${Math.random().toString(36).slice(2,5)}`,
    kind: 'habit',
    key: h.icon,
    label: `${h.name} +${h.step}${h.unit} · 刚刚`,
    period: 'month',
    isNew: true
  });
  renderAll();
  if (reopenPopover) openHabitPopover();
  showToast(`${h.name} ${h.val}/${h.goal}${h.unit} · 新球已入罐`);
}

function openReminderPopover(ev) {
  if (ev) ev.stopPropagation();
  openOverlay(`
    <div class="inphone-popover" style="margin-top:114px;">
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;">
        <strong style="font-size:13px;">临近提醒雷达（联动日历）</strong>
        <span style="font-size:10px;opacity:0.6;">近 10 天</span>
      </div>
      <div style="display:flex;flex-direction:column;gap:6px;margin-bottom:9px;">
        ${state.data.reminders.map(r => `
          <div style="display:flex;align-items:center;gap:8px;padding:6px 9px;border-radius:12px;background:var(--p-card);">
            <span style="width:7px;height:7px;border-radius:50%;background:${r.color};flex-shrink:0;"></span>
            <div style="flex:1;min-width:0;">
              <div style="font-size:11.8px;font-weight:750;">${r.title}</div>
              <div style="font-size:9.5px;opacity:0.65;">12月${r.dayNum || (6 + r.days)}日 · ${r.repeat}</div>
            </div>
            <span style="font-size:10.5px;font-weight:800;color:${r.color};">${r.days}天后</span>
          </div>
        `).join('')}
      </div>
      <div style="display:flex;gap:6px;">
        <input id="newRemTitle" class="p-input" placeholder="如：3天后续签合同 / 体检" style="flex:1;padding:6px 9px;font-size:11.8px;"/>
        <button class="mini-btn accent" onclick="addQuickReminder()">+ 2天后</button>
      </div>
    </div>
  `, true);
}
function addQuickReminder() {
  const inp = document.getElementById('newRemTitle');
  const t = (inp.value || '').trim() || '还朋友书';
  state.data.reminders.unshift({ id: 'r-' + Date.now(), title: t, days: 2, dayNum: 8, color: '#8B5CF6', repeat: '单次提醒' });
  renderAll();
  openReminderPopover();
  showToast(`已添加提醒：2天后「${t}」`);
}

function openWorkPopover(ev) {
  if (ev) ev.stopPropagation();
  if (state.data.shiftMode === 'shift') {
    const shifts = [
      { name: '白班', start: 480, end: 1200, color: '#2FA4FF' },
      { name: '早班', start: 420, end: 900, color: '#32D583' },
      { name: '中班', start: 840, end: 1320, color: '#FFB020' },
      { name: '夜班', start: 1200, end: 1440, color: '#8B5CF6' },
      { name: '休息', start: 0, end: 0, color: '#8c93a8' }
    ];
    openOverlay(`
      <div class="inphone-popover" style="margin-top:310px;">
        <strong style="font-size:13px;display:block;margin-bottom:8px;">快速调整今日班次（不影响后续循环）</strong>
        <div style="display:flex;gap:6px;flex-wrap:wrap;">
          ${shifts.map(s => `<button class="mini-btn" style="background:${s.color}22;color:${s.color};border:none;padding:7px 12px;" onclick='setTodayShift(${JSON.stringify(s)})'>${s.name}</button>`).join('')}
        </div>
      </div>
    `, true);
    return;
  }
  const ot = state.data.overtime;
  openOverlay(`
    <div class="inphone-popover" style="margin-top:295px;">
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:6px;">
        <strong style="font-size:13px;">5×8 轻记加班</strong>
        <span style="font-size:10.5px;color:#D97706;font-weight:750;">今日 +${ot.todayHours}h · 本月 ${ot.monthHours}h</span>
      </div>
      <div style="font-size:11px;opacity:0.72;margin-bottom:8px;">常规 9–18 点不占表盘主环，只把加班段点亮成外缘琥珀弧：</div>
      <div style="display:flex;gap:6px;margin-bottom:9px;">
        <button class="mini-btn" style="flex:1;padding:7px;" onclick="quickAddOvertime(0.5,true)">+0.5h</button>
        <button class="mini-btn" style="flex:1;padding:7px;" onclick="quickAddOvertime(1,true)">+1h</button>
        <button class="mini-btn" style="flex:1;padding:7px;" onclick="quickAddOvertime(2,true)">+2h</button>
        <button class="mini-btn danger" onclick="clearTodayOvertime()">清零</button>
      </div>
      <div style="display:flex;gap:6px;">
        <button class="mini-btn ${ot.mode === 'leave' ? 'accent' : ''}" style="flex:1;" onclick="setOtMode('leave')">换调休（${ot.monthHours}h）</button>
        <button class="mini-btn ${ot.mode === 'pay' ? 'accent' : ''}" style="flex:1;" onclick="setOtMode('pay')">算加班费（¥${Math.round(ot.monthHours * ot.hourlyRate)}）</button>
      </div>
    </div>
  `, true);
}

function openOverlapListPopover(minute) {
  const hits = getLiveEvents().filter(e => minute >= e.start - 5 && minute <= e.end + 5).sort((a, b) => a.start - b.start);
  const sm = snap(minute, 15);
  openOverlay(`
    <div class="inphone-popover" style="margin-top:190px;">
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;">
        <strong style="font-size:13px;">${fmtTime(minute)} 并发日程（${hits.length} 条）</strong>
        <button class="mini-btn accent" style="padding:3px 9px;font-size:10px;" onclick="openQuickEventSheet(${sm}, ${Math.min(1440, sm + 60)})">＋ 叠加新建</button>
      </div>
      <div style="display:flex;flex-direction:column;gap:6px;max-height:240px;overflow-y:auto;">
        ${hits.map(e => `
          <div class="evt-row" onclick="closeOverlay();selectEvent('${e.id}')">
            <div class="evt-bar" style="background:${e.color};"></div>
            <div class="evt-meta">
              <div class="evt-name">${e.title}</div>
              <div class="evt-sub">${fmtTime(e.start)}–${fmtTime(e.end)}</div>
            </div>
            <span style="font-size:10px;color:var(--brand-violet);font-weight:700;">编辑 ›</span>
          </div>
        `).join('')}
      </div>
    </div>
  `, true);
}

function openJarPeriodPopover() {
  openOverlay(`
    <div class="inphone-popover" style="margin-top:96px;width:230px;">
      <strong style="font-size:12px;display:block;margin-bottom:8px;">统计周期（球径自动缩放）</strong>
      <div style="display:flex;flex-direction:column;gap:5px;">
        ${[['month', '2026年12月（大球）'], ['year', '2026 全年（中球）'], ['all', '全部累计（密集小球）']].map(([k, lbl]) => `
          <button class="mini-btn ${state.jarPeriod === k ? 'accent' : ''}" style="justify-content:space-between;padding:7px 11px;" onclick="setJarPeriod('${k}');closeOverlay();">
            <span>${lbl}</span>${state.jarPeriod === k ? '✓' : ''}
          </button>
        `).join('')}
      </div>
    </div>
  `, true);
}

function openAddHabitPopover() {
  const existing = new Set(state.data.habits.map(h => h.icon));
  const avail = Object.entries(HABIT_CATALOG).filter(([k]) => !existing.has(k));
  openOverlay(`
    <div class="inphone-popover" style="margin-top:110px;">
      <strong style="font-size:13px;display:block;margin-bottom:8px;">快速添加一个习惯球</strong>
      ${avail.length ? `
        <div style="display:grid;grid-template-columns:repeat(3,1fr);gap:8px;">
          ${avail.map(([k, m]) => `
            <button class="mood-pick-btn" style="background:var(--p-card);" onclick="addHabitFromCatalog('${k}')">
              ${habitOrbSVG(k, 34, state.orbStyle)}
              <span>${m.label}</span>
            </button>
          `).join('')}
        </div>
      ` : `<div style="font-size:11.5px;opacity:0.7;">8 颗预设习惯球已全部添加！</div>`}
    </div>
  `, true);
}

function addHabitFromCatalog(iconKey) {
  const meta = getHabitMeta(iconKey);
  state.data.habits.push({ id: 'h-' + Date.now(), name: meta.label, icon: iconKey, val: 1, goal: 1, step: 1, unit: '次', minute: 1140, done: true });
  state.data.jarBalls.push({ id: 'jb-h-' + Date.now(), kind: 'habit', key: iconKey, label: `${meta.label} · 刚刚`, period: 'month', isNew: true });
  closeOverlay();
  renderAll();
  showToast(`已添加习惯「${meta.label}」并掉入一颗新球`);
}

function openCalendarLayersPopover() {
  const items = [['shift', '排班 / 加班微标', '#2FA4FF'], ['habits', '习惯完成圆点', '#32D583'], ['mood', '心情琉璃色点', '#FFB020'], ['reminders', 'N天后提醒红点', '#FF6F47']];
  openOverlay(`
    <div class="inphone-popover" style="margin-top:96px;">
      <strong style="font-size:12.5px;display:block;margin-bottom:8px;">日历显示图层（替代常驻胶囊条）</strong>
      <div style="display:flex;flex-direction:column;gap:6px;">
        ${items.map(([k, lbl, col]) => `
          <div style="display:flex;align-items:center;gap:8px;padding:6px 8px;border-radius:11px;background:var(--p-card);cursor:pointer;" onclick="state.calLayers['${k}']=!state.calLayers['${k}'];renderPhone();openCalendarLayersPopover();">
            <i style="width:8px;height:8px;border-radius:50%;background:${col};display:block;"></i>
            <span style="font-size:12px;font-weight:650;">${lbl}</span>
            <span class="ios-switch ${state.calLayers[k] ? 'on' : ''}"></span>
          </div>
        `).join('')}
      </div>
    </div>
  `, true);
}

function openSharePosterPopover() {
  openOverlay(`
    <div class="inphone-popover" style="margin-top:150px;text-align:center;">
      <div style="padding:16px;border-radius:18px;background:linear-gradient(145deg,#1d2238,#35256b);color:#fff;margin-bottom:10px;">
        <div style="font-size:10px;opacity:0.7;letter-spacing:0.08em;">CADENO · 2026年${state.insightsMonth}月</div>
        <div style="font-family:var(--font-round);font-size:38px;font-weight:900;margin:4px 0;">86<span style="font-size:14px;opacity:0.75;"> 分</span></div>
        <div style="display:flex;justify-content:center;gap:6px;margin:8px 0;">
          ${['calm','joy','neutral'].map(m => moodOrbSVG(m, 28, state.orbStyle)).join('')}
        </div>
        <div style="font-size:11px;opacity:0.86;">积攒 ${state.data.jarBalls.filter(b => b.period === 'month').length} 颗琉璃球 · 连续打卡 11 天</div>
      </div>
      <div style="display:flex;gap:8px;justify-content:center;">
        <button class="mini-btn" onclick="closeOverlay()">关闭</button>
        <button class="mini-btn accent" onclick="closeOverlay();showToast('已模拟保存高清节律海报到相册')">保存海报</button>
      </div>
    </div>
  `, true);
}

function openQuickEventSheet(startMin, endMin) {
  const s = startMin != null ? startMin : snap(state.nowMinute + 30, 30);
  const e = endMin != null ? endMin : Math.min(1440, s + 60);
  openOverlay(`
    <div class="inphone-compact-sheet">
      <div class="sheet-grabber"></div>
      <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:8px;">
        <strong style="font-size:13.5px;">新建日程 · 紧凑半浮卡</strong>
        <span style="font-size:10px;opacity:0.6;">仅露 4 个核心项</span>
      </div>
      <input id="qTitle" class="p-input" placeholder="准备做什么？（如：和设计师过表盘）" />
      <div style="display:flex;gap:7px;margin-top:8px;">
        <input id="qStart" class="p-input" type="time" value="${fmtTime(s)}" style="flex:1;"/>
        <span style="align-self:center;opacity:0.5;">→</span>
        <input id="qEnd" class="p-input" type="time" value="${fmtTime(Math.min(1439, e))}" style="flex:1;"/>
      </div>
      <div class="color-row">
        ${['#2FA4FF','#32D583','#FF6F47','#8B5CF6','#FFB020'].map(c => `
          <button class="c-swatch ${draftColor === c ? 'active' : ''}" style="background:${c};" onclick="draftColor='${c}';this.parentElement.querySelectorAll('.c-swatch').forEach(x=>x.classList.remove('active'));this.classList.add('active');"></button>
        `).join('')}
        <span style="margin-left:auto;font-size:10.5px;opacity:0.68;">提前15分提醒</span>
      </div>
      <div style="display:flex;justify-content:space-between;align-items:center;margin-top:10px;">
        <button class="mini-btn" onclick="showToast('点此才展开：重复规则 / 跨天 / 地点 / 备注')">展开更多 ▾</button>
        <div style="display:flex;gap:6px;">
          <button class="mini-btn" onclick="closeOverlay()">取消</button>
          <button class="mini-btn accent" onclick="saveQuickEvent()">保存落环</button>
        </div>
      </div>
    </div>
  `, false);
  setTimeout(() => { const el = document.getElementById('qTitle'); if (el) el.focus(); }, 60);
}
function parseTimeStr(t) {
  const [h, m] = (t || '09:00').split(':').map(Number);
  return (h || 0) * 60 + (m || 0);
}
function saveQuickEvent() {
  const title = (document.getElementById('qTitle').value || '').trim() || '新日程';
  const s = parseTimeStr(document.getElementById('qStart').value);
  let e = parseTimeStr(document.getElementById('qEnd').value);
  if (e <= s) e = Math.min(1440, s + 45);
  const id = 'e-' + Date.now();
  state.data.events.push({ id, title, start: s, end: e, kind: 'event', color: draftColor, customColor: true, done: false });
  state.scrubMinute = null;
  state.tipVisible = false;
  state.selectedId = id;
  closeOverlay();
  renderAll();
  showToast(`已落环：${title}（${fmtTime(s)}–${fmtTime(e)}）`);
}

/* ===== Actions & Global Sync ===== */
function setActiveTab(tab) {
  state.activeTab = tab;
  closeOverlay();
  renderPhone();
  const captions = {
    today: '拖住紫色玻璃针并停住，针尖外侧会自动弹出液态玻璃新建浮窗；点空白处归位。',
    calendar: '点任意日期看单日液态玻璃面板与 44px 迷你表盘；右上角收起了图层开关。',
    accumulate: '点罐子摇一摇、点单颗球弹跳查看；点下方习惯卡可单罐隔离，点 + 直接掉球。',
    insights: '3 枚透镜替代旧版 7 张平铺大卡，支持按 5×8 / 倒班画像自动切换工时口径。',
    settings: '设置里所有开关（排班 / 加班换算 / 表盘 / 球体 / 材质）均可真实点按联动。'
  };
  document.getElementById('phoneCaption').textContent = captions[tab] || '';
}
function jumpToPhoneTab(tab) {
  setActiveTab(tab);
  document.getElementById('prototype').scrollIntoView({ behavior: 'smooth', block: 'start' });
}

function setScheme(k, switchToToday = false) {
  state.scheme = k;
  state.focusedLane = null;
  if (switchToToday && state.activeTab !== 'today') state.activeTab = 'today';
  document.querySelectorAll('#schemeGrid .choice-card').forEach(el => el.classList.toggle('active', el.dataset.scheme === k));
  renderAll();
}
function setCOverlap(m) {
  state.cOverlapMode = m;
  document.querySelectorAll('#cOverlapGroup .ctrl-pill').forEach(el => el.classList.toggle('active', el.dataset.co === m));
  renderAll();
}
function setTipMode(m) {
  state.tipMode = m;
  document.querySelectorAll('#tipModeGroup .ctrl-pill').forEach(el => el.classList.toggle('active', el.dataset.tm === m));
  if (m === 'off') state.tipVisible = false;
  else if (state.scrubMinute != null) state.tipVisible = true;
  renderPhone();
}
function setCardMaterial(m) {
  state.cardMaterial = m;
  document.querySelectorAll('#materialGroup .ctrl-pill').forEach(el => el.classList.toggle('active', el.dataset.mat === m));
  renderPhone();
}
function setOrbStyle(s) {
  state.orbStyle = s;
  document.querySelectorAll('#orbStyleGroup .ctrl-pill').forEach(el => el.classList.toggle('active', el.dataset.orb === s));
  renderAll();
  showToast(`已切换球体风格：${{ glass: '清透琉璃微颜', clay: '丝绒柔光潮玩', minimal: '极简情绪色珠' }[s]}`);
}
function setPersona(k) {
  state.persona = k;
  state.data = makePersonaData(k);
  state.selectedId = null;
  state.scrubMinute = null;
  state.tipVisible = false;
  state.focusedLane = null;
  state.jarScope = 'all';
  setShiftStyle(k === 'shift' ? 'rim' : (k === 'student' ? 'sector' : 'overtime'), false);
  document.querySelectorAll('#personaGroup .ctrl-pill').forEach(el => el.classList.toggle('active', el.dataset.persona === k));
  renderAll({ dropFresh: true });
}
function setShiftStyle(s, rerender = true) {
  state.shiftStyle = s;
  document.querySelectorAll('#shiftStyleGroup .ctrl-pill').forEach(el => el.classList.toggle('active', el.dataset.shiftstyle === s));
  if (rerender) renderAll();
}
function setCenterMode(m) {
  state.centerMode = m;
  document.querySelectorAll('#centerModeGroup .ctrl-pill').forEach(el => el.classList.toggle('active', el.dataset.cm === m));
  renderPhone();
}
function setCornerStyle(s) {
  state.cornerStyle = s;
  document.querySelectorAll('#cornerStyleGroup .ctrl-pill').forEach(el => el.classList.toggle('active', el.dataset.cs === s));
  renderPhone();
}
function setSkin(id) {
  state.skinId = id;
  document.querySelectorAll('#skinGrid .skin-card').forEach(el => el.classList.toggle('active', el.dataset.skin === id));
  renderAll();
}

function handleBlankTap() {
  const had = state.scrubMinute != null || state.selectedId != null || state.focusedLane != null;
  state.scrubMinute = null;
  state.tipVisible = false;
  state.selectedId = null;
  state.focusedLane = null;
  renderPhone();
  if (had) showToast(`紫针已自动归位 · ${fmtTime(state.nowMinute)}`);
}
function demoPointerStop(minute) {
  state.activeTab = 'today';
  state.selectedId = null;
  state.scrubMinute = minute;
  state.tipVisible = state.tipMode !== 'off';
  renderPhone();
  document.getElementById('prototype').scrollIntoView({ behavior: 'smooth', block: 'start' });
  showToast(`紫针停在 ${fmtTime(minute)} · 点针尖外侧浮窗试操作`);
}
function stressFiveOverlap() {
  state.activeTab = 'today';
  setScheme('C', true);
  const cols = ['#2FA4FF', '#32D583', '#FF6F47', '#8B5CF6', '#FFB020'];
  const names = ['多方对齐会', '架构评审', '客户回访', '设计走查', '临时答疑'];
  // Avoid duplicating endlessly if already injected
  const base = 840;
  for (let i = 0; i < 5; i++) {
    state.data.events.push({
      id: `st-${Date.now()}-${i}`,
      title: names[i],
      start: base + i * 10,
      end: base + 120 - (i % 2) * 15,
      kind: 'event',
      color: cols[i],
      customColor: true,
      done: false
    });
  }
  renderAll();
  showToast(state.cOverlapMode === 'thin' ? '已注入 5 条并发：自动收细为精密彩线（切右侧看上限3道）' : '已注入 5 条并发：保持 3 粗道 + 溢出角标');
}

function selectEvent(id) {
  state.scrubMinute = null;
  state.tipVisible = false;
  state.selectedId = (state.selectedId === id) ? null : id;
  renderPhone();
}
function clearSelection() { state.selectedId = null; renderPhone(); }
function resetPointer() { state.scrubMinute = null; state.tipVisible = false; renderPhone(); showToast(`紫针已归位 · ${fmtTime(state.nowMinute)}`); }
function toggleFocusLane(idx) { state.focusedLane = state.focusedLane === idx ? null : idx; renderPhone(); }
function toggleDone(id) { const e = state.data.events.find(x => x.id === id); if (e) { e.done = !e.done; renderAll(); } }
function deleteEvent(id) { state.data.events = state.data.events.filter(x => x.id !== id); if (state.selectedId === id) state.selectedId = null; renderAll(); showToast('已删除日程'); }
function nudgeSelected(delta) {
  const e = state.data.events.find(x => x.id === state.selectedId);
  if (!e) return;
  const dur = e.end - e.start;
  e.start = Math.max(0, Math.min(1440 - dur, e.start + delta));
  e.end = e.start + dur;
  renderAll();
}
function setTodayShift(s) { state.data.shiftBlock = s.end > 0 ? s : null; closeOverlay(); renderAll(); showToast(`今日已改为「${s.name}」`); }
function quickAddOvertime(h, keepOpen = false) {
  state.data.overtime.todayHours = +(state.data.overtime.todayHours + h).toFixed(1);
  state.data.overtime.monthHours = +(state.data.overtime.monthHours + h).toFixed(1);
  if (state.shiftStyle === 'off') setShiftStyle('overtime', false);
  renderAll();
  if (keepOpen) openWorkPopover();
  showToast(`已记加班 +${h}h（外圈琥珀弧已同步）`);
}
function clearTodayOvertime() {
  state.data.overtime.monthHours = Math.max(0, +(state.data.overtime.monthHours - state.data.overtime.todayHours).toFixed(1));
  state.data.overtime.todayHours = 0;
  renderAll();
  openWorkPopover();
}
function setOtMode(mode) { state.data.overtime.mode = mode; renderAll(); openWorkPopover(); }
function setOtModeInInsights() {
  state.data.overtime.mode = state.data.overtime.mode === 'leave' ? 'pay' : 'leave';
  renderPhone();
  showToast(`加班默认换算：${state.data.overtime.mode === 'leave' ? '换调休' : '算加班费'}`);
}
function injectCrossDay() {
  state.activeTab = 'today';
  if (!state.data.events.some(e => e.crossToNext)) {
    state.data.events.push({ id: 'cd-n-' + Date.now(), title: '跨夜航班/值守', start: 1335, end: 1440, kind: 'event', color: '#8B5CF6', customColor: true, done: false, crossToNext: true, spanTag: '→次日01:30' });
  } else {
    state.data.events.push({ id: 'cd-p-' + Date.now(), title: '昨日延续任务', start: 0, end: 150, kind: 'event', color: '#2FA4FF', customColor: true, done: true, crossFromPrev: true, spanTag: '续昨日' });
  }
  if (!state.data.allDay.some(a => a.badge.includes('跨'))) {
    state.data.allDay.push({ title: '杭州出差 · 第2/3天', color: '#2FA4FF', badge: '跨3天' });
  }
  renderAll();
  showToast('已注入跨夜日程（平口接续 + 顶部横跨条）');
}
function resetCurrentPersona() { setPersona(state.persona); showToast('已重置示例数据'); }
function toggleDemoSpin() {
  state.demoSpin = !state.demoSpin;
  const btn = document.getElementById('btnDemoSpin');
  btn.textContent = state.demoSpin ? '⏸ 停止演示旋转' : '▶ 演示紫针旋转';
  btn.classList.toggle('active', state.demoSpin);
}

/* Accumulate helpers */
function toggleJarView() { state.jarView = state.jarView === 'jar' ? 'rings' : 'jar'; renderPhone(); }
function setJarPeriod(p) { state.jarPeriod = p; renderPhone({ dropFresh: true }); }
function setJarScope(s) { state.jarScope = s; renderPhone({ dropFresh: true }); }
function toggleIsolateHabit(iconKey) {
  const target = `habit:${iconKey}`;
  state.jarScope = state.jarScope === target ? 'all' : target;
  state.jarView = 'jar';
  renderPhone({ dropFresh: true });
}
function shakeJar() {
  if (jarSim) {
    jarSim.shake();
  }
}
function dropRandomBall(kind) {
  if (state.activeTab !== 'accumulate') state.activeTab = 'accumulate';
  state.jarView = 'jar';
  if (kind === 'mood') {
    const m = MOODS[Math.floor(Math.random() * MOODS.length)];
    state.data.mood = m.id;
    state.data.jarBalls.push({ id: `jb-m-${Date.now()}-${Math.random().toString(36).slice(2,5)}`, kind: 'mood', key: m.id, label: `${m.name} · 刚刚`, period: 'month', isNew: true });
    showToast(`掉入「${m.short}」琉璃球`);
  } else {
    const keys = Object.keys(HABIT_CATALOG);
    const k = keys[Math.floor(Math.random() * keys.length)];
    state.data.jarBalls.push({ id: `jb-h-${Date.now()}-${Math.random().toString(36).slice(2,5)}`, kind: 'habit', key: k, label: `${getHabitMeta(k).label} · 刚刚`, period: 'month', isNew: true });
    showToast(`掉入「${getHabitMeta(k).label}」习惯球`);
  }
  renderPhone();
}

/* Calendar & Insights & Settings helpers */
function selectCalDay(d) { state.calSelectedDay = d; renderPhone(); }
function setCalViewMode(m) { state.calViewMode = m; renderPhone(); }
function openCycleGeneratorPopover() {
  openOverlay(`
    <div class="inphone-popover" style="margin-top:110px;">
      <strong style="font-size:13px;display:block;margin-bottom:6px;">循环排班生成器（完整保留）</strong>
      <div style="font-size:11px;opacity:0.72;margin-bottom:8px;">iOS 端点击顶栏 ✦ 直接打开原版 <code>CycleGeneratorSheet</code>，一键铺满全年：</div>
      <div style="display:flex;flex-direction:column;gap:6px;">
        <button class="mini-btn blue" style="justify-content:space-between;padding:8px 12px;" onclick="setPersona('shift');closeOverlay();showToast('已套用「四班二运转」示例');"><span>四班二运转（白白夜夜休休）</span><span>应用</span></button>
        <button class="mini-btn" style="justify-content:space-between;padding:8px 12px;" onclick="closeOverlay();showToast('iOS 原版支持任意自定义周期模板');"><span>做一休一 / 上四休二 / 三班倒</span><span>保留</span></button>
      </div>
    </div>
  `, true);
}
function setInsightsLens(l) { state.insightsLens = l; renderPhone(); }
function shiftInsightsMonth(delta) {
  state.insightsMonth = ((state.insightsMonth - 1 + delta + 12) % 12) + 1;
  renderPhone();
}
function cycleSchemeFromSettings() {
  const ord = ['A', 'B', 'C'];
  setScheme(ord[(ord.indexOf(state.scheme) + 1) % 3], false);
  showToast(`已切换表盘架构：方案 ${state.scheme}`);
}
function cycleOrbStyle() {
  const ord = ['glass', 'clay', 'minimal'];
  setOrbStyle(ord[(ord.indexOf(state.orbStyle) + 1) % 3]);
}
function cycleCardMaterial() {
  const ord = ['liquid', 'frost', 'pure'];
  const next = ord[(ord.indexOf(state.cardMaterial) + 1) % 3];
  setCardMaterial(next);
  showToast(`卡片材质：${{ liquid: '液态玻璃', frost: '柔和磨砂', pure: '纯净轻白' }[next]}`);
}
function cycleSkin() {
  const idx = SKINS.findIndex(s => s.id === state.skinId);
  setSkin(SKINS[(idx + 1) % SKINS.length].id);
  showToast(`已切换皮肤：${getSkin().name}`);
}
function cyclePersona() {
  const ord = ['office', 'shift', 'student', 'stress'];
  setPersona(ord[(ord.indexOf(state.persona) + 1) % ord.length]);
}
function toggleShiftModeFromSettings() {
  setPersona(state.data.shiftMode === 'shift' ? 'office' : 'shift');
  showToast(state.data.shiftMode === 'shift' ? '已开启倒班排班模块' : '已切回 5×8 常规作息（仅轻记加班）');
}

function scrollAndRun(fn) {
  document.getElementById('prototype').scrollIntoView({ behavior: 'smooth', block: 'start' });
  setTimeout(fn, 220);
}
function showToast(msg) {
  const el = document.getElementById('phoneToast');
  if (!el) return;
  el.textContent = msg;
  el.classList.add('show');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => el.classList.remove('show'), 2100);
}

/* ===== Decision Pad ===== */
const QUESTIONS = [
  { key: 'arch', q: '1. 三套表盘架构默认与保留方式？', opts: [
    '三套全保留 · A 为默认免费，B/C 可自由切换（C 配 Pro 皮肤）',
    '三套全保留 · 全部免费开放给用户自选',
    'A/B 免费，C 作为 Pro 进阶布局解锁'
  ]},
  { key: 'cOverlap', q: '2. 方案 C 重叠超过 3 条时怎么处理？', opts: [
    '细线弹性压缩（4–6 条收细，超出 6 条出 +N 气泡）',
    '固定上限 3 道粗胶囊，超出折叠进 +N 气泡',
    '两种策略都放进设置让用户选'
  ]},
  { key: 'pointerTip', q: '3. 紫针停驻外侧快捷新建浮窗？', opts: [
    '拖动停驻 / 松手在针尖外侧弹出液态玻璃新建浮窗 + 点空白自动归位',
    '仅松手后弹出外侧浮窗（拖动中不打扰）',
    '保留底部操作条，不需要针尖外浮窗'
  ]},
  { key: 'material', q: '4. 首页快捷卡片与角标背景材质？', opts: [
    '首页卡片与角标统一采用苹果液态玻璃质感（允许在设置切柔和磨砂）',
    '全局用克制的柔和磨砂玻璃',
    '仅角标与 Tab 栏用液态玻璃，列表卡片保持纯净白'
  ]},
  { key: 'orbStyle', q: '5. 重绘后的心情球 & 习惯矢量球选哪套？', opts: [
    '清透琉璃微颜（光学焦散底光 + 柔和深色微表情 + 矢量习惯球）',
    '丝绒柔光潮玩（柔和缎面 3D + 治愈微表情）',
    '极简情绪色珠（去卡通五官，抽象几何符号）',
    '三套全保留，作为球体外观包让用户选'
  ]},
  { key: 'accumulate', q: '6. 「积攒」页去乱重构方向？', opts: [
    '采用瘦身版：顶栏 3 排合 1 排 + 纯净物理大罐 + 单条分合胶囊',
    '基本认可，想再微调习惯卡片或罐子高度（见下方备注）'
  ]},
  { key: 'insights', q: '7. 「洞察」页去乱重构方向？', opts: [
    '采用 3 透镜版（总览 / 工时加班 / 习惯情绪），告别 7 卡平铺',
    '总览里想保留更多图表（见下方备注）'
  ]},
  { key: 'modal', q: '8. 弹窗三级轻量化改造范围？', opts: [
    '高频原地气泡 + 新建紧凑半浮卡，重型页保留 Push',
    '先落地首页与积攒，其余页面逐步替换'
  ]}
];

function renderDecisions() {
  document.getElementById('decisionGrid').innerHTML = QUESTIONS.map(item => `
    <div class="dec-card">
      <p class="dec-q">${item.q}</p>
      <div class="pill-group">
        ${item.opts.map(opt => `
          <button class="ctrl-pill violet ${state.decisions[item.key] === opt ? 'active' : ''}" onclick='pickDecision("${item.key}", ${JSON.stringify(opt)})'>${opt}</button>
        `).join('')}
      </div>
    </div>
  `).join('');
}
function pickDecision(k, val) { state.decisions[k] = val; renderDecisions(); }
function copyDecision() {
  const note = document.getElementById('extraNote').value.trim();
  const lines = [
    '【日律 · Cadeno 全站 5-Tab 设计拍板 v2】',
    `- 表盘架构：${state.decisions.arch}`,
    `- 方案 C 重叠：${state.decisions.cOverlap}`,
    `- 紫针外浮窗：${state.decisions.pointerTip}`,
    `- 卡片材质：${state.decisions.material}`,
    `- 心情&习惯球：${state.decisions.orbStyle}`,
    `- 积攒重构：${state.decisions.accumulate}`,
    `- 洞察重构：${state.decisions.insights}`,
    `- 弹窗分级：${state.decisions.modal}`,
    `- 当前实时偏好：方案 ${state.scheme} / 皮肤「${getSkin().name}」/ 材质「${state.cardMaterial}」/ 球体「${state.orbStyle}」/ 四角「${state.cornerStyle}」`
  ];
  if (note) lines.push(`- 补充说明：${note}`);
  const text = lines.join('\n');
  if (navigator.clipboard && navigator.clipboard.writeText) {
    navigator.clipboard.writeText(text).then(() => {
      document.getElementById('copyHint').textContent = '✓ 已复制到剪贴板，直接粘贴发回给我即可！';
    }).catch(() => fallbackCopy(text));
  } else fallbackCopy(text);
}
function fallbackCopy(text) {
  const ta = document.createElement('textarea');
  ta.value = text;
  document.body.appendChild(ta);
  ta.select();
  document.execCommand('copy');
  document.body.removeChild(ta);
  document.getElementById('copyHint').textContent = '✓ 已复制！直接粘贴发回给我即可。';
}

/* ===== Init ===== */
document.getElementById('skinGrid').innerHTML = SKINS.map(s => `
  <button class="skin-card ${s.id === state.skinId ? 'active' : ''}" data-skin="${s.id}" onclick="setSkin('${s.id}')">
    <span class="skin-swatch" style="background:${s.swatch};"></span>
    <span>
      <span class="skin-name">${s.name}</span>
      <span class="${s.tier === 'pro' ? 'pro-tag' : 'free-tag'}">${s.tier === 'pro' ? 'PRO 皮肤' : '免费默认'}</span>
    </span>
  </button>
`).join('');

// Live 1-second micro-rotation (does NOT run during demoSpin or drag)
setInterval(() => {
  if (state.drag || state.demoSpin) return;
  state.nowMinute = (state.nowMinute + 1 / 60) % 1440;
  if (state.activeTab === 'today' && state.scrubMinute == null && state.selectedId == null) {
    buildDialSVG(document.getElementById('dialSvg'), state.scheme, { interactive: true, uid: 'main' });
  }
}, 1000);

// Smooth 60fps demo spin loop
let lastRafTs = 0;
function rafSpinLoop(ts) {
  if (state.demoSpin && !state.drag) {
    const dt = lastRafTs ? Math.min(0.05, (ts - lastRafTs) / 1000) : 0.016;
    state.nowMinute = (state.nowMinute + dt * 95) % 1440;
    if (state.activeTab === 'today') {
      buildDialSVG(document.getElementById('dialSvg'), state.scheme, { interactive: true, uid: 'main' });
      const clk = document.querySelector('#dialCenter .center-clock');
      if (clk && state.scrubMinute == null && state.selectedId == null && state.centerMode !== 'remain') {
        clk.textContent = fmtTime(state.nowMinute);
      }
      document.getElementById('statusClock').textContent = fmtTime(state.nowMinute);
    }
  }
  lastRafTs = ts;
  requestAnimationFrame(rafSpinLoop);
}
requestAnimationFrame(rafSpinLoop);

renderDecisions();
renderAll();
