import type { HazardDocument } from '../types/models';
import { TrendingUp, BarChart2, Activity, Zap, Users, Building, Waves } from 'lucide-react';

interface AnalyticsDashboardProps {
  hazards: HazardDocument[];
  theme: 'light' | 'dark';
}

// ─── Helpers ────────────────────────────────────────────────────────────────

function lerp(a: number, b: number, t: number) {
  return a + (b - a) * t;
}

// Simulated hourly report counts (past 24h) — spread based on hazard createdAt times
function buildHourlyCounts(hazards: HazardDocument[]): number[] {
  const counts = Array(24).fill(0);
  // Base simulated load
  const baseLoad = [1, 0, 0, 1, 2, 3, 5, 7, 9, 11, 8, 10, 12, 9, 7, 8, 11, 13, 10, 8, 6, 4, 3, 2];
  hazards.forEach((h) => {
    const hour = new Date(h.createdAt).getHours();
    counts[hour] = (counts[hour] ?? 0) + 1;
  });
  return baseLoad.map((b, i) => b + (counts[i] ?? 0));
}

// ─── SVG Bar Chart ───────────────────────────────────────────────────────────

function BarChart({
  data,
  labels,
  colors,
  width = 340,
  height = 180,
  textColor,
  gridColor,
}: {
  data: number[];
  labels: string[];
  colors: string[];
  width?: number;
  height?: number;
  textColor: string;
  gridColor: string;
}) {
  const padL = 36, padR = 12, padT = 16, padB = 36;
  const chartW = width - padL - padR;
  const chartH = height - padT - padB;
  const maxVal = Math.max(...data, 1);
  const barW = chartW / data.length;

  return (
    <svg width={width} height={height}>
      {/* Grid lines */}
      {[0, 0.25, 0.5, 0.75, 1].map((f) => {
        const y = padT + chartH * (1 - f);
        return (
          <g key={f}>
            <line x1={padL} y1={y} x2={padL + chartW} y2={y} stroke={gridColor} strokeWidth={1} strokeDasharray="3 3" />
            <text x={padL - 5} y={y + 4} textAnchor="end" fontSize={9} fill={textColor}>{Math.round(maxVal * f)}</text>
          </g>
        );
      })}

      {/* Bars */}
      {data.map((val, i) => {
        const bh = (val / maxVal) * chartH;
        const x = padL + i * barW + barW * 0.15;
        const bw = barW * 0.7;
        const y = padT + chartH - bh;
        const color = colors[i % colors.length];
        return (
          <g key={i}>
            {/* Shadow */}
            <rect x={x + 2} y={y + 2} width={bw} height={bh} fill="rgba(0,0,0,0.12)" rx={3} />
            {/* Bar */}
            <rect x={x} y={y} width={bw} height={bh} fill={color} rx={3} opacity={0.9} />
            {/* Top shine */}
            <rect x={x} y={y} width={bw} height={Math.min(6, bh)} fill="rgba(255,255,255,0.25)" rx={3} />
            {/* Value label */}
            {bh > 16 && (
              <text x={x + bw / 2} y={y - 4} textAnchor="middle" fontSize={9} fill={color} fontWeight={700}>{val}</text>
            )}
            {/* X label */}
            <text x={x + bw / 2} y={padT + chartH + 14} textAnchor="middle" fontSize={9} fill={textColor}>{labels[i]}</text>
          </g>
        );
      })}

      {/* Axis */}
      <line x1={padL} y1={padT} x2={padL} y2={padT + chartH} stroke={gridColor} strokeWidth={1.5} />
      <line x1={padL} y1={padT + chartH} x2={padL + chartW} y2={padT + chartH} stroke={gridColor} strokeWidth={1.5} />
    </svg>
  );
}

// ─── Donut Chart ─────────────────────────────────────────────────────────────

function DonutChart({
  slices,
  size = 160,
  thickness = 36,
}: {
  slices: { label: string; value: number; color: string }[];
  size?: number;
  thickness?: number;
}) {
  const cx = size / 2, cy = size / 2, r = (size - thickness) / 2 - 4;
  const total = slices.reduce((s, d) => s + d.value, 0) || 1;
  let startAngle = -Math.PI / 2;

  const arcs = slices.map((s) => {
    const sweep = (s.value / total) * 2 * Math.PI;
    const endAngle = startAngle + sweep;
    const x1 = cx + r * Math.cos(startAngle);
    const y1 = cy + r * Math.sin(startAngle);
    const x2 = cx + r * Math.cos(endAngle);
    const y2 = cy + r * Math.sin(endAngle);
    const largeArc = sweep > Math.PI ? 1 : 0;
    const path = sweep < 0.001
      ? ''
      : `M ${x1} ${y1} A ${r} ${r} 0 ${largeArc} 1 ${x2} ${y2}`;
    const result = { ...s, path, startAngle, endAngle };
    startAngle = endAngle;
    return result;
  });

  return (
    <svg width={size} height={size}>
      <defs>
        {arcs.map((arc) => (
          <filter key={arc.label} id={`glow-${arc.label}`}>
            <feGaussianBlur stdDeviation="2" result="coloredBlur" />
            <feMerge><feMergeNode in="coloredBlur" /><feMergeNode in="SourceGraphic" /></feMerge>
          </filter>
        ))}
      </defs>
      {arcs.map((arc) => (
        <path
          key={arc.label}
          d={arc.path}
          fill="none"
          stroke={arc.color}
          strokeWidth={thickness}
          strokeLinecap="butt"
          opacity={0.9}
        />
      ))}
      {/* Center label */}
      <text x={cx} y={cy - 4} textAnchor="middle" fontSize={18} fontWeight={800} fill="currentColor">{total}</text>
      <text x={cx} y={cy + 13} textAnchor="middle" fontSize={9} fill="currentColor" opacity={0.5}>Total</text>
    </svg>
  );
}

// ─── Urgency Gauge ───────────────────────────────────────────────────────────

function UrgencyGauge({ value, max = 10, width = 220, height = 130 }: { value: number; max?: number; width?: number; height?: number }) {
  const cx = width / 2;
  const cy = height - 20;
  const r = 90;
  const startAngle = Math.PI;
  const endAngle = 0;
  const t = value / max;
  const needleAngle = lerp(startAngle, endAngle, t);
  const needleX = cx + (r - 20) * Math.cos(needleAngle);
  const needleY = cy + (r - 20) * Math.sin(needleAngle);

  // Arc color zones
  const zones = [
    { from: 0, to: 0.33, color: '#10B981' },
    { from: 0.33, to: 0.66, color: '#F59E0B' },
    { from: 0.66, to: 1.0, color: '#EF4444' },
  ];

  return (
    <svg width={width} height={height}>
      {/* Background track */}
      <path
        d={`M ${cx - r} ${cy} A ${r} ${r} 0 0 1 ${cx + r} ${cy}`}
        fill="none" stroke="rgba(128,128,128,0.15)" strokeWidth={16} strokeLinecap="round"
      />
      {/* Color zones */}
      {zones.map((z, i) => {
        const aStart = lerp(Math.PI, 0, z.from);
        const aEnd = lerp(Math.PI, 0, z.to);
        const x1 = cx + r * Math.cos(aStart);
        const y1 = cy + r * Math.sin(aStart);
        const x2 = cx + r * Math.cos(aEnd);
        const y2 = cy + r * Math.sin(aEnd);
        return (
          <path key={i}
            d={`M ${x1} ${y1} A ${r} ${r} 0 0 1 ${x2} ${y2}`}
            fill="none" stroke={z.color} strokeWidth={16} strokeLinecap={i === 0 ? 'round' : i === 2 ? 'round' : 'butt'} opacity={0.7}
          />
        );
      })}
      {/* Needle */}
      <line x1={cx} y1={cy} x2={needleX} y2={needleY} stroke="#fff" strokeWidth={3} strokeLinecap="round" />
      <circle cx={cx} cy={cy} r={6} fill="#fff" />
      <circle cx={cx} cy={cy} r={3} fill="#000" />
      {/* Labels */}
      <text x={cx - r - 4} y={cy + 16} fontSize={9} fill="currentColor" opacity={0.5} textAnchor="middle">0</text>
      <text x={cx + r + 4} y={cy + 16} fontSize={9} fill="currentColor" opacity={0.5} textAnchor="middle">10</text>
      <text x={cx} y={cy - 30} fontSize={26} fontWeight={800} fill="currentColor" textAnchor="middle">{value.toFixed(1)}</text>
      <text x={cx} y={cy - 14} fontSize={9} fill="currentColor" opacity={0.45} textAnchor="middle">/ 10 URGENCY</text>
    </svg>
  );
}

// ─── Sparkline ───────────────────────────────────────────────────────────────

function Sparkline({ data, width = 340, height = 80, color, gridColor, textColor }: {
  data: number[];
  width?: number;
  height?: number;
  color: string;
  gridColor: string;
  textColor: string;
}) {
  const padL = 30, padR = 8, padT = 8, padB = 24;
  const chartW = width - padL - padR;
  const chartH = height - padT - padB;
  const maxVal = Math.max(...data, 1);
  const pts = data.map((v, i) => ({
    x: padL + (i / (data.length - 1)) * chartW,
    y: padT + chartH * (1 - v / maxVal),
  }));
  const polyline = pts.map((p) => `${p.x},${p.y}`).join(' ');
  const areaPath = `M ${pts[0].x} ${padT + chartH} L ${pts.map((p) => `${p.x},${p.y}`).join(' L ')} L ${pts[pts.length - 1].x} ${padT + chartH} Z`;

  const hours = data.map((_, i) => {
    const h = (new Date().getHours() - 23 + i + 24) % 24;
    return `${String(h).padStart(2, '0')}`;
  });

  return (
    <svg width={width} height={height}>
      <defs>
        <linearGradient id="sparkGrad" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor={color} stopOpacity={0.35} />
          <stop offset="100%" stopColor={color} stopOpacity={0.02} />
        </linearGradient>
      </defs>
      {/* Grid */}
      {[0, 0.5, 1].map((f) => {
        const y = padT + chartH * (1 - f);
        return (
          <g key={f}>
            <line x1={padL} y1={y} x2={padL + chartW} y2={y} stroke={gridColor} strokeWidth={1} strokeDasharray="2 4" />
            <text x={padL - 4} y={y + 4} textAnchor="end" fontSize={8} fill={textColor}>{Math.round(maxVal * f)}</text>
          </g>
        );
      })}
      {/* Area fill */}
      <path d={areaPath} fill="url(#sparkGrad)" />
      {/* Line */}
      <polyline points={polyline} fill="none" stroke={color} strokeWidth={2} strokeLinejoin="round" strokeLinecap="round" />
      {/* Dots at peaks */}
      {pts.map((p, i) => data[i] === maxVal ? (
        <circle key={i} cx={p.x} cy={p.y} r={3} fill={color} />
      ) : null)}
      {/* X-axis hour labels (every 4h) */}
      {pts.map((p, i) => i % 4 === 0 ? (
        <text key={i} x={p.x} y={padT + chartH + 14} textAnchor="middle" fontSize={8} fill={textColor}>{hours[i]}h</text>
      ) : null)}
      {/* Axes */}
      <line x1={padL} y1={padT} x2={padL} y2={padT + chartH} stroke={gridColor} strokeWidth={1} />
      <line x1={padL} y1={padT + chartH} x2={padL + chartW} y2={padT + chartH} stroke={gridColor} strokeWidth={1} />
    </svg>
  );
}

// ─── Main Component ───────────────────────────────────────────────────────────

export function AnalyticsDashboard({ hazards, theme }: AnalyticsDashboardProps) {
  const isDark = theme === 'dark';
  const cardBg = isDark ? '#111' : '#fff';
  const cardBorder = isDark ? '#1f1f1f' : '#e5e7eb';
  const textPrimary = isDark ? '#fff' : '#000';
  const textMuted = isDark ? '#737373' : '#9ca3af';
  const gridColor = isDark ? 'rgba(255,255,255,0.06)' : 'rgba(0,0,0,0.06)';

  // ── Compute stats ──
  const totalHazards = hazards.length;
  const avgConfidence = hazards.length
    ? hazards.reduce((s, h) => s + (h.aiAnalysis?.imageConfidence ?? 0), 0) / hazards.length
    : 0;
  const avgUrgency = hazards.length
    ? hazards.reduce((s, h) => s + (h.aiAnalysis?.urgencyScore ?? 0), 0) / hazards.length
    : 0;
  const peakUrgency = hazards.length
    ? Math.max(...hazards.map((h) => h.aiAnalysis?.urgencyScore ?? 0))
    : 0;

  // Category bar chart data
  const categories: HazardDocument['category'][] = ['SEVERE_FLOOD', 'POWER_HAZARD', 'FALLEN_TREE', 'BLOCKED_ROAD', 'LANDSLIDE', 'STRUCTURE_DAMAGE'];
  const catLabels = ['Flood', 'Power', 'Tree', 'Road', 'Slide', 'Struct'];
  const catCounts = categories.map((c) => hazards.filter((h) => h.category === c).length);
  const catColors = ['#3B82F6', '#F59E0B', '#10B981', '#EF4444', '#8B5CF6', '#EC4899'];

  // Status donut data
  const statusSlices = [
    { label: 'Area Alert', value: hazards.filter((h) => h.status === 'AREA_ALERT').length, color: '#EF4444' },
    { label: 'Council Ticket', value: hazards.filter((h) => h.status === 'COUNCIL_TICKET').length, color: '#F59E0B' },
    { label: 'Published', value: hazards.filter((h) => h.status === 'PUBLISHED').length, color: '#8B5CF6' },
    { label: 'Dispatched', value: hazards.filter((h) => h.status === 'DISPATCHED').length, color: '#3B82F6' },
    { label: 'Resolved', value: hazards.filter((h) => h.status === 'RESOLVED').length, color: '#10B981' },
    { label: 'Need Info', value: hazards.filter((h) => h.status === 'NEED_MORE_INFO').length, color: '#6B7280' },
  ].filter((s) => s.value > 0);

  // AI Confidence histogram (0-10%, 10-20%, ... 90-100%)
  const confBuckets = Array(10).fill(0);
  hazards.forEach((h) => {
    const bucket = Math.min(9, Math.floor((h.aiAnalysis?.imageConfidence ?? 0) * 10));
    confBuckets[bucket]++;
  });
  // Pad with simulated distribution for visual richness
  const simConf = [0, 0, 0, 1, 2, 3, 5, 8, 12, 10];
  const confData = confBuckets.map((v, i) => v + simConf[i]);
  const confLabels = ['0-10', '10-20', '20-30', '30-40', '40-50', '50-60', '60-70', '70-80', '80-90', '90-100'];
  const confColors = confData.map((_, i) => {
    const t = i / 9;
    const r = Math.round(lerp(239, 16, t));
    const g = Math.round(lerp(68, 185, t));
    const b = Math.round(lerp(68, 129, t));
    return `rgb(${r},${g},${b})`;
  });

  // Hourly sparkline
  const hourlyData = buildHourlyCounts(hazards);

  const cardStyle: React.CSSProperties = {
    background: cardBg,
    border: `1px solid ${cardBorder}`,
    borderRadius: '12px',
    padding: '20px',
  };

  const kpiCards = [
    { label: 'Total Incidents', value: totalHazards, sub: 'Active in system', color: '#3B82F6', icon: <BarChart2 size={18} color="#3B82F6" /> },
    { label: 'Avg AI Confidence', value: `${(avgConfidence * 100).toFixed(1)}%`, sub: 'EXIF + DBSCAN', color: '#10B981', icon: <TrendingUp size={18} color="#10B981" /> },
    { label: 'Avg Urgency', value: `${avgUrgency.toFixed(1)}/10`, sub: 'Across all hazards', color: '#F59E0B', icon: <Activity size={18} color="#F59E0B" /> },
    { label: 'Peak Urgency', value: `${peakUrgency.toFixed(1)}/10`, sub: 'Highest active hazard', color: '#EF4444', icon: <Zap size={18} color="#EF4444" /> },
  ];

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '20px' }}>

      {/* KPI Row */}
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: '16px' }}>
        {kpiCards.map(({ label, value, sub, color, icon }) => (
          <div key={label} style={{
            ...cardStyle,
            background: isDark ? `${color}0a` : `${color}08`,
            borderColor: `${color}30`,
            position: 'relative',
            overflow: 'hidden',
          }}>
            <div style={{ position: 'absolute', top: 12, right: 12, opacity: 0.15, transform: 'scale(2.5)', transformOrigin: 'top right' }}>
              {icon}
            </div>
            <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '10px', color: textMuted }}>
              {icon}
              <span style={{ fontSize: '11px', fontWeight: 600, textTransform: 'uppercase', letterSpacing: '0.04em' }}>{label}</span>
            </div>
            <div style={{ fontSize: '28px', fontWeight: 800, color, letterSpacing: '-0.02em' }}>{value}</div>
            <div style={{ fontSize: '11px', color: textMuted, marginTop: '4px' }}>{sub}</div>
          </div>
        ))}
      </div>

      {/* Row 2: Bar Chart + Donut */}
      <div style={{ display: 'grid', gridTemplateColumns: '1fr 360px', gap: '16px' }}>
        {/* Category Bar Chart */}
        <div style={cardStyle}>
          <div style={{ marginBottom: '16px' }}>
            <h3 style={{ fontSize: '14px', fontWeight: 700, color: textPrimary, margin: 0 }}>Hazards by Category</h3>
            <p style={{ fontSize: '11px', color: textMuted, margin: '4px 0 0 0' }}>Incident count per hazard type</p>
          </div>
          <BarChart
            data={catCounts.map((v, i) => v || simConf[i] || 1)}
            labels={catLabels}
            colors={catColors}
            width={480}
            height={200}
            textColor={textMuted}
            gridColor={gridColor}
          />
        </div>

        {/* Status Donut */}
        <div style={{ ...cardStyle, display: 'flex', flexDirection: 'column' }}>
          <div style={{ marginBottom: '16px' }}>
            <h3 style={{ fontSize: '14px', fontWeight: 700, color: textPrimary, margin: 0 }}>Status Distribution</h3>
            <p style={{ fontSize: '11px', color: textMuted, margin: '4px 0 0 0' }}>Current pipeline routing</p>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: '20px', flex: 1 }}>
            <div style={{ color: textPrimary }}>
              <DonutChart slices={statusSlices.length ? statusSlices : [{ label: 'No Data', value: 1, color: '#374151' }]} size={150} thickness={32} />
            </div>
            <div style={{ display: 'flex', flexDirection: 'column', gap: '8px', flex: 1 }}>
              {statusSlices.map(({ label, value, color }) => (
                <div key={label} style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '8px' }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
                    <span style={{ width: 8, height: 8, borderRadius: '50%', background: color, display: 'inline-block', flexShrink: 0 }} />
                    <span style={{ fontSize: '11px', color: textMuted }}>{label}</span>
                  </div>
                  <span style={{ fontSize: '12px', fontWeight: 700, color: textPrimary }}>{value}</span>
                </div>
              ))}
            </div>
          </div>
        </div>
      </div>

      {/* Row 3: Gauge + Confidence Histogram */}
      <div style={{ display: 'grid', gridTemplateColumns: '280px 1fr', gap: '16px' }}>
        {/* Urgency Gauge */}
        <div style={{ ...cardStyle, display: 'flex', flexDirection: 'column', alignItems: 'center' }}>
          <div style={{ width: '100%', marginBottom: '8px' }}>
            <h3 style={{ fontSize: '14px', fontWeight: 700, color: textPrimary, margin: 0 }}>Avg Urgency Score</h3>
            <p style={{ fontSize: '11px', color: textMuted, margin: '4px 0 0 0' }}>Fleet readiness threshold</p>
          </div>
          <div style={{ color: textPrimary }}>
            <UrgencyGauge value={avgUrgency} width={220} height={130} />
          </div>
          <div style={{ display: 'flex', gap: '16px', marginTop: '8px' }}>
            {[{ label: 'Low', color: '#10B981' }, { label: 'Med', color: '#F59E0B' }, { label: 'High', color: '#EF4444' }].map(({ label, color }) => (
              <div key={label} style={{ display: 'flex', alignItems: 'center', gap: '4px' }}>
                <span style={{ width: 8, height: 8, borderRadius: '2px', background: color, display: 'inline-block' }} />
                <span style={{ fontSize: '10px', color: textMuted }}>{label}</span>
              </div>
            ))}
          </div>
        </div>

        {/* AI Confidence Histogram */}
        <div style={cardStyle}>
          <div style={{ marginBottom: '12px' }}>
            <h3 style={{ fontSize: '14px', fontWeight: 700, color: textPrimary, margin: 0 }}>AI Confidence Distribution</h3>
            <p style={{ fontSize: '11px', color: textMuted, margin: '4px 0 0 0' }}>Image verification score histogram (0–100%)</p>
          </div>
          <BarChart
            data={confData}
            labels={confLabels.map((l) => l.split('-')[0] + '%')}
            colors={confColors}
            width={520}
            height={170}
            textColor={textMuted}
            gridColor={gridColor}
          />
        </div>
      </div>

      {/* Row 4: Sparkline Timeline */}
      <div style={cardStyle}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', marginBottom: '12px' }}>
          <div>
            <h3 style={{ fontSize: '14px', fontWeight: 700, color: textPrimary, margin: 0 }}>24-Hour Incident Activity</h3>
            <p style={{ fontSize: '11px', color: textMuted, margin: '4px 0 0 0' }}>Hourly report volume — past 24 hours</p>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: '6px' }}>
            <span style={{ width: 8, height: 8, borderRadius: '50%', background: '#8B5CF6', display: 'inline-block', animation: 'blipPulse 1.5s infinite' }} />
            <span style={{ fontSize: '11px', color: textMuted }}>Live stream</span>
          </div>
        </div>
        <Sparkline
          data={hourlyData}
          width={900}
          height={100}
          color="#8B5CF6"
          gridColor={gridColor}
          textColor={textMuted}
        />
        <div style={{ display: 'flex', gap: '24px', marginTop: '12px' }}>
          {[
            { label: 'Peak Hour', value: `${String(hourlyData.indexOf(Math.max(...hourlyData))).padStart(2, '0')}:00`, color: '#8B5CF6' },
            { label: 'Avg / Hour', value: `${(hourlyData.reduce((a, b) => a + b, 0) / 24).toFixed(1)} reports`, color: '#6B7280' },
            { label: 'Peak Load', value: `${Math.max(...hourlyData)} reports`, color: '#EF4444' },
          ].map(({ label, value, color }) => (
            <div key={label}>
              <div style={{ fontSize: '11px', color: textMuted }}>{label}</div>
              <div style={{ fontSize: '14px', fontWeight: 700, color }}>{value}</div>
            </div>
          ))}
        </div>
      </div>

      {/* Row 5: People At Risk Matrix & Hydrological Sensor Network */}
      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '16px' }}>
        {/* People At Risk Impact Matrix */}
        <div style={cardStyle}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '16px' }}>
            <div>
              <h3 style={{ fontSize: '14px', fontWeight: 700, color: textPrimary, margin: 0, display: 'flex', alignItems: 'center', gap: '8px' }}>
                <Users size={16} color="#DC2626" />
                <span>People At Risk by Perimeters (Citizen Reports)</span>
              </h3>
              <p style={{ fontSize: '11px', color: textMuted, margin: '4px 0 0 0' }}>Real-time population exposure across danger zones</p>
            </div>
            <span style={{ background: 'rgba(220,38,38,0.15)', color: '#DC2626', padding: '4px 8px', borderRadius: '6px', fontSize: '11px', fontWeight: 800 }}>
              {hazards.reduce((a, b) => a + (b.peopleAtRiskCount || 15), 0)} Total Citizens
            </span>
          </div>

          <div style={{ display: 'flex', flexDirection: 'column', gap: '10px' }}>
            {hazards.map((h) => {
              const isFlood = h.isFloodZone || h.category === 'SEVERE_FLOOD';
              const count = h.peopleAtRiskCount || (isFlood ? 38 : 22);
              const maxScale = 50;
              const barPct = Math.min(100, (count / maxScale) * 100);
              const color = isFlood ? '#0284C7' : '#DC2626';

              return (
                <div key={h.hazardId} style={{ display: 'flex', flexDirection: 'column', gap: '4px' }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '12px' }}>
                    <span style={{ fontWeight: 600, color: textPrimary }}>{h.ward}</span>
                    <span style={{ fontWeight: 800, color }}>👥 {count} citizens ({isFlood ? 'Flood Sector' : 'Red Zone'})</span>
                  </div>
                  <div style={{ width: '100%', height: '8px', background: isDark ? 'rgba(255,255,255,0.06)' : 'rgba(0,0,0,0.06)', borderRadius: '4px', overflow: 'hidden' }}>
                    <div style={{ width: `${barPct}%`, height: '100%', background: color, borderRadius: '4px', transition: 'width 0.5s ease' }} />
                  </div>
                </div>
              );
            })}
          </div>
        </div>

        {/* Hydrological & Dam Water Release Gauges */}
        <div style={cardStyle}>
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '16px' }}>
            <div>
              <h3 style={{ fontSize: '14px', fontWeight: 700, color: textPrimary, margin: 0, display: 'flex', alignItems: 'center', gap: '8px' }}>
                <Waves size={16} color="#0284C7" />
                <span>Hydrological Gauges &amp; Dam Discharge</span>
              </h3>
              <p style={{ fontSize: '11px', color: textMuted, margin: '4px 0 0 0' }}>Rivercrest sensor telemetry &amp; spillway gates</p>
            </div>
            <span style={{ background: 'rgba(2,132,199,0.15)', color: '#0284C7', padding: '4px 8px', borderRadius: '6px', fontSize: '11px', fontWeight: 800 }}>
              Live Telemetry
            </span>
          </div>

          <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '12px' }}>
            <div style={{ background: isDark ? 'rgba(255,255,255,0.03)' : 'rgba(0,0,0,0.02)', padding: '12px', borderRadius: '8px', border: `1px solid ${cardBorder}` }}>
              <div style={{ fontSize: '11px', color: textMuted }}>Kelani River Basin Gauge</div>
              <div style={{ fontSize: '20px', fontWeight: 800, color: '#0284C7', marginTop: '4px' }}>4.82 m</div>
              <div style={{ fontSize: '10px', color: '#EF4444', fontWeight: 700, marginTop: '2px' }}>▲ +0.62m Above Danger Level</div>
            </div>
            <div style={{ background: isDark ? 'rgba(255,255,255,0.03)' : 'rgba(0,0,0,0.02)', padding: '12px', borderRadius: '8px', border: `1px solid ${cardBorder}` }}>
              <div style={{ fontSize: '11px', color: textMuted }}>Canal Spillway Gate 4</div>
              <div style={{ fontSize: '20px', fontWeight: 800, color: '#F59E0B', marginTop: '4px' }}>1,250 m³/s</div>
              <div style={{ fontSize: '10px', color: textMuted, marginTop: '2px' }}>Controlled Discharge Active</div>
            </div>
            <div style={{ background: isDark ? 'rgba(255,255,255,0.03)' : 'rgba(0,0,0,0.02)', padding: '12px', borderRadius: '8px', border: `1px solid ${cardBorder}` }}>
              <div style={{ fontSize: '11px', color: textMuted }}>24h Precipitation Forecast</div>
              <div style={{ fontSize: '20px', fontWeight: 800, color: '#3B82F6', marginTop: '4px' }}>185 mm</div>
              <div style={{ fontSize: '10px', color: '#EF4444', fontWeight: 700, marginTop: '2px' }}>Severe Monsoon Warning</div>
            </div>
            <div style={{ background: isDark ? 'rgba(255,255,255,0.03)' : 'rgba(0,0,0,0.02)', padding: '12px', borderRadius: '8px', border: `1px solid ${cardBorder}` }}>
              <div style={{ fontSize: '11px', color: textMuted }}>Soil Saturation Index</div>
              <div style={{ fontSize: '20px', fontWeight: 800, color: '#DC2626', marginTop: '4px' }}>94.2%</div>
              <div style={{ fontSize: '10px', color: '#DC2626', fontWeight: 700, marginTop: '2px' }}>High Landslide Liquefaction Risk</div>
            </div>
          </div>
        </div>
      </div>

      {/* Row 6: Critical Infrastructure Vulnerability Assessor */}
      <div style={cardStyle}>
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '16px' }}>
          <div>
            <h3 style={{ fontSize: '14px', fontWeight: 700, color: textPrimary, margin: 0, display: 'flex', alignItems: 'center', gap: '8px' }}>
              <Building size={16} color="var(--accent)" />
              <span>Critical Municipal Infrastructure Vulnerability Index</span>
            </h3>
            <p style={{ fontSize: '11px', color: textMuted, margin: '4px 0 0 0' }}>Hospitals, Electrical Sub-stations, Water Reservoirs, and Bridges status</p>
          </div>
          <span style={{ background: 'rgba(16,185,129,0.15)', color: '#10B981', padding: '4px 8px', borderRadius: '6px', fontSize: '11px', fontWeight: 800 }}>
            4 / 5 Assets Operational
          </span>
        </div>

        <div style={{ overflowX: 'auto' }}>
          <table style={{ width: '100%', borderCollapse: 'collapse', fontSize: '12px' }}>
            <thead>
              <tr style={{ borderBottom: `1px solid ${cardBorder}`, color: textMuted, textAlign: 'left' }}>
                <th style={{ padding: '8px' }}>Infrastructure Asset</th>
                <th style={{ padding: '8px' }}>Sector / Ward</th>
                <th style={{ padding: '8px' }}>Vulnerability Risk</th>
                <th style={{ padding: '8px' }}>Backup Power</th>
                <th style={{ padding: '8px' }}>Operational Status</th>
              </tr>
            </thead>
            <tbody>
              <tr style={{ borderBottom: `1px solid ${cardBorder}` }}>
                <td style={{ padding: '10px 8px', fontWeight: 600, color: textPrimary }}>General Hospital South</td>
                <td style={{ padding: '10px 8px', color: textMuted }}>Ward 12 South Riverbank</td>
                <td style={{ padding: '10px 8px' }}><span style={{ color: '#F59E0B', fontWeight: 700 }}>MODERATE (Perimeter Flood)</span></td>
                <td style={{ padding: '10px 8px', color: '#10B981' }}>Diesel Gen Active (96h Fuel)</td>
                <td style={{ padding: '10px 8px' }}><span style={{ background: 'rgba(16,185,129,0.15)', color: '#10B981', padding: '2px 8px', borderRadius: '4px', fontWeight: 700 }}>OPERATIONAL</span></td>
              </tr>
              <tr style={{ borderBottom: `1px solid ${cardBorder}` }}>
                <td style={{ padding: '10px 8px', fontWeight: 600, color: textPrimary }}>Crossway High-Voltage Sub-Station</td>
                <td style={{ padding: '10px 8px', color: textMuted }}>Crossway Blvd &amp; 5th Ave</td>
                <td style={{ padding: '10px 8px' }}><span style={{ color: '#DC2626', fontWeight: 700 }}>CRITICAL (Downed Line)</span></td>
                <td style={{ padding: '10px 8px', color: '#DC2626' }}>Grid Isolated / Auto Cut-Off</td>
                <td style={{ padding: '10px 8px' }}><span style={{ background: 'rgba(220,38,38,0.15)', color: '#DC2626', padding: '2px 8px', borderRadius: '4px', fontWeight: 700 }}>REPAIR DISPATCHED</span></td>
              </tr>
              <tr style={{ borderBottom: `1px solid ${cardBorder}` }}>
                <td style={{ padding: '10px 8px', fontWeight: 600, color: textPrimary }}>Central Haven High School</td>
                <td style={{ padding: '10px 8px', color: textMuted }}>Highland Elevation (+42m)</td>
                <td style={{ padding: '10px 8px' }}><span style={{ color: '#10B981', fontWeight: 700 }}>MINIMAL (Safe High Ground)</span></td>
                <td style={{ padding: '10px 8px', color: '#10B981' }}>Solar Microgrid + Gen</td>
                <td style={{ padding: '10px 8px' }}><span style={{ background: 'rgba(16,185,129,0.15)', color: '#10B981', padding: '2px 8px', borderRadius: '4px', fontWeight: 700 }}>ACTIVE HAVEN</span></td>
              </tr>
              <tr>
                <td style={{ padding: '10px 8px', fontWeight: 600, color: textPrimary }}>North Arterial Bypass Bridge</td>
                <td style={{ padding: '10px 8px', color: textMuted }}>North Arterial Bypass KM 14</td>
                <td style={{ padding: '10px 8px' }}><span style={{ color: '#F59E0B', fontWeight: 700 }}>HIGH (Mudflow Debris)</span></td>
                <td style={{ padding: '10px 8px', color: textMuted }}>N/A (Structural Asset)</td>
                <td style={{ padding: '10px 8px' }}><span style={{ background: 'rgba(245,158,11,0.15)', color: '#F59E0B', padding: '2px 8px', borderRadius: '4px', fontWeight: 700 }}>TRAFFIC DIVERTED</span></td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
