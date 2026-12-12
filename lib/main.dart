import React, { useEffect, useMemo, useState } from 'react';
import {
  I18nManager,
  Pressable,
  ScrollView,
  StatusBar,
  StyleSheet,
  Text,
  View,
} from 'react-native';
import AsyncStorage from '@react-native-async-storage/async-storage';

I18nManager.allowRTL(true);
I18nManager.forceRTL(true);

const INK = '#173B33';
const GREEN = '#245A49';
const GOLD = '#D1A64B';
const PAPER = '#F6F5EF';
const MUTED = '#718079';
const STORAGE = 'quran7-progress-v1';
const TOTAL_PAGES = 604;
const MEM_DAYS = 312;

const months = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

const weekdays = [
  'الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء',
  'الخميس', 'الجمعة', 'السبت',
];

const digits = (value: number | string) =>
  String(value).replace(/\d/g, (d) => '٠١٢٣٤٥٦٧٨٩'[Number(d)]);

const dateKey = (d: Date) =>
  `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;

const dayOfYear = (d: Date) =>
  Math.floor(
    (new Date(d.getFullYear(), d.getMonth(), d.getDate()).getTime() -
      new Date(d.getFullYear(), 0, 1).getTime()) /
      86400000
  );

const startOfWeekSunday = (d: Date) => {
  const x = new Date(d);
  x.setDate(x.getDate() - x.getDay());
  return x;
};

function getTask(date: Date) {
  const ordinal = dayOfYear(date);
  const slot = ordinal % 7;
  const week = Math.floor(ordinal / 7);

  if (slot === 6 || ordinal >= 364) {
    const first = Math.min(week * 6, MEM_DAYS);
    const last = Math.min(first + 6, MEM_DAYS);
    const from = Math.floor((first * TOTAL_PAGES) / MEM_DAYS) + 1;
    const to = Math.floor((last * TOTAL_PAGES) / MEM_DAYS);

    return {
      type: 'review' as const,
      from: Math.min(from, TOTAL_PAGES),
      to: Math.max(from, to),
      label: 'مراجعة وتثبيت',
      detail: `مراجعة محفوظ الأسبوع: الصفحات ${digits(
        Math.min(from, TOTAL_PAGES)
      )}–${digits(Math.max(from, to))}`,
    };
  }

  const index = week * 6 + slot;
  const from = Math.floor((index * TOTAL_PAGES) / MEM_DAYS) + 1;
  const to = Math.floor(((index + 1) * TOTAL_PAGES) / MEM_DAYS);

  return {
    type: 'memorize' as const,
    from: Math.min(from, TOTAL_PAGES),
    to: Math.max(from, to),
    label: 'الحفظ الجديد',
    detail: `حفظ الصفحات ${digits(
      Math.min(from, TOTAL_PAGES)
    )}–${digits(Math.max(from, to))} من المصحف`,
  };
}

function monthProgress(
  year: number,
  month: number,
  completed: Record<string, boolean>
) {
  const days = new Date(year, month + 1, 0).getDate();
  let done = 0;

  for (let n = 1; n <= days; n++) {
    if (completed[dateKey(new Date(year, month, n))]) done++;
  }

  return { done, days };
}

export default function App() {
  const now = new Date();

  const [year, setYear] = useState(2027);
  const [month, setMonth] = useState(
    now.getFullYear() === 2027 ? now.getMonth() : 0
  );
  const [selected, setSelected] = useState(() => new Date(2027, 0, 1));
  const [completed, setCompleted] = useState<Record<string, boolean>>({});
  const [loaded, setLoaded] = useState(false);
  const [tab, setTab] = useState<'plan' | 'progress'>('plan');

  useEffect(() => {
    AsyncStorage.getItem(STORAGE)
      .then((raw) => {
        if (raw) setCompleted(JSON.parse(raw));
      })
      .catch(() => {})
      .finally(() => setLoaded(true));
  }, []);

  useEffect(() => {
    if (loaded) {
      AsyncStorage.setItem(STORAGE, JSON.stringify(completed)).catch(() => {});
    }
  }, [completed, loaded]);

  const key = dateKey(selected);
  const task = getTask(selected);
  const isDone = !!completed[key];
  const weekStart = startOfWeekSunday(selected);

  const weekTasks = useMemo(
    () =>
      Array.from({ length: 7 }, (_, i) => {
        const d = new Date(weekStart);
        d.setDate(weekStart.getDate() + i);

        return {
          date: d,
          task: getTask(d),
          done: !!completed[dateKey(d)],
        };
      }),
    [weekStart.getTime(), completed]
  );

  const monthData = monthProgress(year, month, completed);
  const overallDone = Object.values(completed).filter(Boolean).length;
  const pct = Math.min(100, Math.round((overallDone / 365) * 100));
  const monthStartOffset = new Date(year, month, 1).getDay();
  const monthDays = new Date(year, month + 1, 0).getDate();

  const cells: Array<number | null> = [
    ...Array(monthStartOffset).fill(null),
    ...Array.from({ length: monthDays }, (_, i) => i + 1),
  ];

  while (cells.length % 7) cells.push(null);

  const toggleComplete = () => {
    setCompleted((prev) => ({ ...prev, [key]: !prev[key] }));
  };

  const chooseDay = (n: number) => {
    setSelected(new Date(year, month, n));
  };

  const changeMonth = (offset: number) => {
    const d = new Date(year, month + offset, 1);
    setYear(d.getFullYear());
    setMonth(d.getMonth());
  };

  return (
    <View style={s.root}>
      <StatusBar barStyle="light-content" />

      <ScrollView
        contentContainerStyle={s.content}
        showsVerticalScrollIndicator={false}
      >
        <View style={s.header}>
          <View style={s.headerTop}>
            <View>
              <Text style={s.eyebrow}>
                مَرْكَزُ الْإِحْسَانِ لِتَحْفِيظِ الْقُرْآنِ
              </Text>
              <Text style={s.headerTitle}>خُطَّتِي الْقُرْآنِيَّة</Text>
            </View>

            <View style={s.badge}>
              <Text style={s.badgeNum}>٧</Text>
              <Text style={s.badgeLabel}>الطالب</Text>
            </View>
          </View>

          <Text style={s.student}>معتصم فارس الحاج</Text>

          <View style={s.annual}>
            <Text style={s.annualText}>رحلة حفظ القرآن الكريم كاملًا</Text>
            <Text style={s.annualYear}>{digits(year)} هـ/م</Text>
          </View>
        </View>

        <View style={s.tabs}>
          <Pressable
            onPress={() => setTab('plan')}
            style={[s.tab, tab === 'plan' && s.tabActive]}
          >
            <Text style={[s.tabText, tab === 'plan' && s.tabTextActive]}>
              الخطة اليومية
            </Text>
          </Pressable>

          <Pressable
            onPress={() => setTab('progress')}
            style={[s.tab, tab === 'progress' && s.tabActive]}
          >
            <Text style={[s.tabText, tab === 'progress' && s.tabTextActive]}>
              متابعة الإنجاز
            </Text>
          </Pressable>
        </View>

        {tab === 'plan' ? (
          <>
            <View style={s.monthHeading}>
              <Pressable onPress={() => changeMonth(1)} style={s.arrow}>
                <Text style={s.arrowText}>‹</Text>
              </Pressable>

              <View style={{ alignItems: 'center' }}>
                <Text style={s.monthTitle}>
                  {months[month]} {digits(year)}
                </Text>
                <Text style={s.monthSub}>
                  {digits(monthData.done)} من {digits(monthData.days)} يومًا
                  منجزًا
                </Text>
              </View>

              <Pressable onPress={() => changeMonth(-1)} style={s.arrow}>
                <Text style={s.arrowText}>›</Text>
              </Pressable>
            </View>

            <View style={s.calendar}>
              {weekdays.map((w) => (
                <Text key={w} style={s.weekday}>
                  {w.slice(0, 1)}
                </Text>
              ))}

              {cells.map((n, i) => {
                if (!n) {
                  return <View key={`empty-${i}`} style={s.dayCell} />;
                }

                const d = new Date(year, month, n);
                const k = dateKey(d);
                const active = k === key;
                const done = !!completed[k];

                return (
                  <Pressable
                    key={k}
                    onPress={() => chooseDay(n)}
                    style={[
                      s.dayCell,
                      active && s.selectedDay,
                      done && !active && s.completedDay,
                    ]}
                  >
                    <Text
                      style={[
                        s.dayText,
                        active && s.selectedDayText,
                        done && !active && s.completedDayText,
                      ]}
                    >
                      {digits(n)}
                    </Text>

                    <View
                      style={[
                        s.dot,
                        getTask(d).type === 'review'
                          ? s.reviewDot
                          : s.newDot,
                        active && s.activeDot,
                      ]}
                    />
                  </Pressable>
                );
              })}
            </View>

            <View style={s.taskCard}>
              <View style={s.taskTop}>
                <View
                  style={[
                    s.typePill,
                    task.type === 'review' ? s.reviewPill : s.newPill,
                  ]}
                >
                  <Text
                    style={[
                      s.typePillText,
                      task.type === 'review'
                        ? s.reviewPillText
                        : s.newPillText,
                    ]}
                  >
                    {task.type === 'review' ? 'يوم مراجعة' : 'حفظ جديد'}
                  </Text>
                </View>

                <Text style={s.taskDate}>
                  {weekdays[selected.getDay()]}، {digits(selected.getDate())}{' '}
                  {months[selected.getMonth()]}
                </Text>
              </View>

              <Text style={s.taskTitle}>{task.label}</Text>
              <Text style={s.taskDetail}>{task.detail}</Text>

              <View style={s.rule} />

              <Text style={s.tipTitle}>طريقة الحفظ المقترحة</Text>
              <Text style={s.tip}>
                استمع إلى الآيات، ثم اقرأها من المصحف بتدبّر، واحفظها مقطعًا
                مقطعًا. سمّع المقرر غيبًا، وراجِع محفوظ الأمس قبل بدء الجديد.
              </Text>

              <Pressable
                onPress={toggleComplete}
                style={[
                  s.completeButton,
                  isDone && s.completeButtonDone,
                ]}
              >
                <Text style={s.completeButtonText}>
                  {isDone ? '✓   أُنجز ورد اليوم' : 'أتممتُ ورد اليوم'}
                </Text>
              </Pressable>
            </View>

            <View style={s.weekTitleRow}>
              <Text style={s.sectionTitle}>برنامج الأسبوع</Text>
              <Text style={s.weekCaption}>٦ أيام حفظ · يوم مراجعة</Text>
            </View>

            <View style={s.weekCard}>
              {weekTasks.map((item, i) => (
                <View
                  key={i}
                  style={[s.weekRow, i === 6 && s.lastRow]}
                >
                  <View
                    style={[
                      s.weekIcon,
                      item.task.type === 'review'
                        ? s.weekIconReview
                        : s.weekIconNew,
                    ]}
                  >
                    <Text style={s.weekIconText}>
                      {item.task.type === 'review' ? '↻' : '۞'}
                    </Text>
                  </View>

                  <View style={s.weekInfo}>
                    <Text style={s.weekDay}>
                      {weekdays[item.date.getDay()]} ·{' '}
                      {digits(item.date.getDate())}{' '}
                      {months[item.date.getMonth()]}
                    </Text>
                    <Text style={s.weekDetail}>{item.task.detail}</Text>
                  </View>

                  <Text
                    style={[
                      s.weekCheck,
                      item.done && s.weekCheckDone,
                    ]}
                  >
                    {item.done ? '✓' : '○'}
                  </Text>
                </View>
              ))}
            </View>
          </>
        ) : (
          <>
            <View style={s.progressHero}>
              <Text style={s.progressLabel}>إنجاز الخطة السنوية</Text>
              <Text style={s.progressBig}>
                {digits(overallDone)}
                <Text style={s.progressOf}> / ٣٦٥ يومًا</Text>
              </Text>

              <View style={s.progressTrack}>
                <View
                  style={[s.progressFill, { width: `${pct}%` }]}
                />
              </View>

              <Text style={s.progressSmall}>
                أكملتَ {digits(pct)}٪ من أيام الخطة
              </Text>
            </View>

            <View style={s.statRow}>
              <View style={s.statCard}>
                <Text style={s.statValue}>{digits(overallDone)}</Text>
                <Text style={s.statLabel}>يومًا منجزًا</Text>
              </View>

              <View style={s.statCard}>
                <Text style={s.statValue}>
                  {digits(365 - overallDone)}
                </Text>
                <Text style={s.statLabel}>يومًا متبقيًا</Text>
              </View>
            </View>

            <Text style={s.sectionTitle}>إنجاز الأشهر</Text>

            <View style={s.monthGrid}>
              {months.map((m, i) => {
                const p = monthProgress(year, i, completed);

                return (
                  <Pressable
                    key={m}
                    onPress={() => {
                      setMonth(i);
                      setTab('plan');
                      setSelected(new Date(year, i, 1));
                    }}
                    style={s.monthCard}
                  >
                    <Text style={s.monthCardName}>{m}</Text>
                    <Text style={s.monthCardValue}>
                      {digits(p.done)}
                      <Text style={s.monthCardTotal}>
                        {' '}
                        / {digits(p.days)}
                      </Text>
                    </Text>

                    <View style={s.miniTrack}>
                      <View
                        style={[
                          s.miniFill,
                          {
                            width: `${
                              p.days ? (p.done / p.days) * 100 : 0
                            }%`,
                          },
                        ]}
                      />
                    </View>
                  </Pressable>
                );
              })}
            </View>

            <View style={s.noteCard}>
              <Text style={s.noteTitle}>عن الخطة</Text>
              <Text style={s.noteText}>
                تُقسَّم صفحات المصحف ذي ٦٠٤ صفحات على ٣١٢ يومًا للحفظ، بمعدل
                صفحة أو صفحتين يوميًّا. خُصِّص اليوم السابع من كل أسبوع للمراجعة
                والتثبيت. علامة الإنجاز محفوظة على هذا الجهاز.
              </Text>
            </View>
          </>
        )}

        <View style={s.footer}>
          <Text style={s.footerText}>بِالْقُرْآنِ تَحْيَا الْقُلُوبُ</Text>
          <Text style={s.footerSub}>
            خُطَّةٌ مُيَسَّرَةٌ · وَرْدٌ يَوْمِيٌّ · مُرَاجَعَةٌ مُنْتَظَمَةٌ
          </Text>
        </View>
      </ScrollView>

      <View style={s.bottomBar}>
        <Text style={s.bottomText}>
          خُطَّتي القرآنيّة   •   الطالب رقم ٧
        </Text>
      </View>
    </View>
  );
}

const s = StyleSheet.create({
  root: { flex: 1, backgroundColor: PAPER },
  content: { paddingBottom: 24 },

  header: {
    backgroundColor: INK,
    paddingTop: 52,
    paddingHorizontal: 22,
    paddingBottom: 22,
    borderBottomLeftRadius: 25,
    borderBottomRightRadius: 25,
  },
  headerTop: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  eyebrow: {
    color: '#C4D5C9',
    fontSize: 10,
    textAlign: 'right',
    letterSpacing: 0.4,
  },
  headerTitle: {
    color: '#FFF9EA',
    fontSize: 25,
    fontWeight: '800',
    textAlign: 'right',
    marginTop: 4,
  },
  badge: {
    width: 52,
    height: 52,
    borderRadius: 18,
    backgroundColor: '#FFFFFF18',
    borderColor: '#D1A64B',
    borderWidth: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  badgeNum: { color: '#E4C477', fontSize: 23, fontWeight: '800' },
  badgeLabel: { color: '#D5E0D9', fontSize: 9, marginTop: -2 },
  student: {
    color: '#F4EBD6',
    fontSize: 15,
    fontWeight: '600',
    textAlign: 'right',
    marginTop: 17,
  },
  annual: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    borderTopColor: '#FFFFFF24',
    borderTopWidth: 1,
    marginTop: 16,
    paddingTop: 12,
  },
  annualText: { color: '#C6D8CC', fontSize: 12 },
  annualYear: { color: '#E3C777', fontWeight: '700', fontSize: 13 },

  tabs: {
    flexDirection: 'row',
    backgroundColor: '#E8EAE3',
    marginHorizontal: 20,
    marginTop: 18,
    padding: 4,
    borderRadius: 14,
  },
  tab: { flex: 1, alignItems: 'center', paddingVertical: 10, borderRadius: 11 },
  tabActive: { backgroundColor: '#fff', elevation: 2 },
  tabText: { fontSize: 13, color: MUTED, fontWeight: '600' },
  tabTextActive: { color: INK, fontWeight: '800' },

  monthHeading: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginHorizontal: 22,
    marginTop: 20,
    marginBottom: 12,
  },
  monthTitle: { color: INK, fontSize: 19, fontWeight: '800' },
  monthSub: { color: MUTED, fontSize: 11, marginTop: 2 },
  arrow: {
    height: 38,
    width: 38,
    backgroundColor: '#fff',
    borderRadius: 13,
    alignItems: 'center',
    justifyContent: 'center',
  },
  arrowText: { color: GREEN, fontSize: 25, lineHeight: 28 },

  calendar: {
    marginHorizontal: 18,
    padding: 10,
    backgroundColor: '#fff',
    borderRadius: 18,
    flexDirection: 'row',
    flexWrap: 'wrap',
    elevation: 1,
  },
  weekday: {
    width: '14.2857%',
    textAlign: 'center',
    color: MUTED,
    fontSize: 11,
    fontWeight: '700',
    paddingVertical: 7,
  },
  dayCell: {
    width: '14.2857%',
    height: 42,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: 12,
    marginVertical: 1,
  },
  selectedDay: { backgroundColor: INK },
  completedDay: { backgroundColor: '#EAF3EB' },
  dayText: { fontSize: 13, color: '#283F37', fontWeight: '600' },
  selectedDayText: { color: '#fff' },
  completedDayText: { color: GREEN },
  dot: { width: 4, height: 4, borderRadius: 2, marginTop: 1 },
  newDot: { backgroundColor: GOLD },
  reviewDot: { backgroundColor: '#93A99A' },
  activeDot: { backgroundColor: '#E7C977' },

  taskCard: {
    marginHorizontal: 18,
    marginTop: 16,
    backgroundColor: '#fff',
    borderRadius: 20,
    padding: 18,
    borderWidth: 1,
    borderColor: '#EEECE3',
  },
  taskTop: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  typePill: { paddingHorizontal: 10, paddingVertical: 5, borderRadius: 9 },
  newPill: { backgroundColor: '#F8F0DC' },
  reviewPill: { backgroundColor: '#EAF1EA' },
  typePillText: { fontSize: 10, fontWeight: '800' },
  newPillText: { color: '#98752E' },
  reviewPillText: { color: GREEN },
  taskDate: { color: MUTED, fontSize: 11 },
  taskTitle: {
    color: INK,
    fontSize: 20,
    fontWeight: '800',
    textAlign: 'right',
    marginTop: 16,
  },
  taskDetail: {
    color: GREEN,
    textAlign: 'right',
    fontSize: 14,
    fontWeight: '600',
    marginTop: 7,
    lineHeight: 23,
  },
  rule: { height: 1, backgroundColor: '#F0EFE9', marginVertical: 15 },
  tipTitle: { color: INK, fontWeight: '800', textAlign: 'right', fontSize: 13 },
  tip: {
    color: MUTED,
    textAlign: 'right',
    fontSize: 12,
    lineHeight: 21,
    marginTop: 6,
  },
  completeButton: {
    backgroundColor: GREEN,
    borderRadius: 13,
    alignItems: 'center',
    paddingVertical: 13,
    marginTop: 16,
  },
  completeButtonDone: {
    backgroundColor: '#E5F0E7',
    borderWidth: 1,
    borderColor: '#B7CFB8',
  },
  completeButtonText: { color: '#fff', fontWeight: '800', fontSize: 14 },

  weekTitleRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginHorizontal: 21,
    marginTop: 22,
    marginBottom: 10,
  },
  sectionTitle: {
    color: INK,
    fontSize: 16,
    fontWeight: '800',
    textAlign: 'right',
    marginHorizontal: 21,
    marginTop: 21,
    marginBottom: 10,
  },
  weekCaption: { color: MUTED, fontSize: 10 },
  weekCard: {
    marginHorizontal: 18,
    borderRadius: 18,
    backgroundColor: '#fff',
    paddingHorizontal: 14,
    paddingVertical: 2,
  },
  weekRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingVertical: 11,
    borderBottomWidth: 1,
    borderBottomColor: '#F1F0EB',
  },
  lastRow: { borderBottomWidth: 0 },
  weekIcon: {
    width: 33,
    height: 33,
    borderRadius: 11,
    alignItems: 'center',
    justifyContent: 'center',
  },
  weekIconNew: { backgroundColor: '#F8F0DC' },
  weekIconReview: { backgroundColor: '#EAF1EA' },
  weekIconText: { color: GREEN, fontSize: 17 },
  weekInfo: { flex: 1, paddingHorizontal: 10 },
  weekDay: { color: INK, textAlign: 'right', fontSize: 12, fontWeight: '700' },
  weekDetail: { color: MUTED, textAlign: 'right', fontSize: 10, marginTop: 3 },
  weekCheck: { color: '#C6CDC8', fontSize: 18 },
  weekCheckDone: { color: '#388360' },

  progressHero: {
    marginHorizontal: 18,
    marginTop: 21,
    borderRadius: 20,
    backgroundColor: INK,
    padding: 20,
  },
  progressLabel: { color: '#C8D9CE', textAlign: 'right', fontSize: 12 },
  progressBig: {
    color: '#FFF8E8',
    textAlign: 'right',
    fontSize: 34,
    fontWeight: '800',
    marginTop: 8,
  },
  progressOf: { color: '#CBD8CF', fontSize: 13, fontWeight: '500' },
  progressTrack: {
    height: 8,
    backgroundColor: '#FFFFFF2B',
    borderRadius: 5,
    marginTop: 12,
    overflow: 'hidden',
  },
  progressFill: { height: 8, backgroundColor: GOLD, borderRadius: 5 },
  progressSmall: {
    color: '#D4E0D8',
    textAlign: 'right',
    fontSize: 11,
    marginTop: 8,
  },
  statRow: { flexDirection: 'row', marginHorizontal: 18, marginTop: 12, gap: 10 },
  statCard: {
    flex: 1,
    backgroundColor: '#fff',
    borderRadius: 16,
    padding: 16,
    alignItems: 'center',
  },
  statValue: { color: GREEN, fontSize: 24, fontWeight: '800' },
  statLabel: { color: MUTED, fontSize: 11, marginTop: 4 },
  monthGrid: {
    marginHorizontal: 18,
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: 9,
  },
  monthCard: { width: '31.4%', padding: 12, borderRadius: 14, backgroundColor: '#fff' },
  monthCardName: {
    color: MUTED,
    fontSize: 10,
    textAlign: 'right',
    fontWeight: '600',
  },
  monthCardValue: {
    color: INK,
    fontSize: 17,
    textAlign: 'right',
    fontWeight: '800',
    marginTop: 4,
  },
  monthCardTotal: { color: MUTED, fontSize: 10, fontWeight: '500' },
  miniTrack: {
    height: 4,
    borderRadius: 3,
    backgroundColor: '#EBEEE9',
    marginTop: 7,
  },
  miniFill: { height: 4, borderRadius: 3, backgroundColor: GOLD },
  noteCard: {
    marginHorizontal: 18,
    marginTop: 18,
    backgroundColor: '#EFEFE7',
    borderRadius: 17,
    padding: 16,
  },
  noteTitle: { textAlign: 'right', color: INK, fontWeight: '800', fontSize: 13 },
  noteText: {
    textAlign: 'right',
    color: MUTED,
    fontSize: 11,
    lineHeight: 20,
    marginTop: 7,
  },

  footer: { alignItems: 'center', paddingTop: 24, paddingBottom: 14 },
  footerText: { color: GREEN, fontSize: 12, fontWeight: '800' },
  footerSub: { color: '#99A49D', fontSize: 9, marginTop: 6 },
  bottomBar: { backgroundColor: INK, paddingVertical: 10, alignItems: 'center' },
  bottomText: { color: '#DFE9E0', fontSize: 10 },
});
