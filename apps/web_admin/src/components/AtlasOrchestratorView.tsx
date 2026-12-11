import { useState } from 'react';
import {
  Cpu,
  Radio,
  CheckCircle2,
  XCircle,
  ShieldCheck,
  RefreshCw,
  AlertTriangle,
  Truck,
} from 'lucide-react';
import type { HazardDocument } from '../types/models';

interface AgentNode {
  id: number;
  name: string;
  responsibility: string;
  output: string;
  confidence: number;
  gatedOnHuman: boolean;
}

interface LoraNode {
  nodeId: string;
  hardware: string;
  sector: string;
  waterCm: number;
  tempC: number;
  humidityPct: number;
  pressureHpa: number;
  rssi: number;
  snr: number;
}

interface ApprovalItem {
  id: string;
  agent: string;
  category: string;
  title: string;
  recommendation: string;
  status: 'PENDING' | 'APPROVED' | 'REJECTED';
}

interface Props {
  hazards: HazardDocument[];
}

export function AtlasOrchestratorView({ hazards }: Props) {
  const [loraNodes, setLoraNodes] = useState<LoraNode[]>([
    {
      nodeId: 'LORA-ESP32-01',
      hardware: 'TTGO ESP32 SX1276 + Ultrasonic',
      sector: 'Ward 12 - Riverbank Bridge',
      waterCm: 132.4,
      tempC: 27.8,
      humidityPct: 94.0,
      pressureHpa: 994.2,
      rssi: -78,
      snr: 8.5,
    },
    {
      nodeId: 'LORA-ESP32-02',
      hardware: 'ESP32 LoRa + BMP280 + DHT22',
      sector: 'Lowland Market Square',
      waterCm: 88.0,
      tempC: 28.1,
      humidityPct: 91.5,
      pressureHpa: 995.0,
      rssi: -84,
      snr: 6.8,
    },
    {
      nodeId: 'LORA-ESP32-03',
      hardware: 'Arduino MKR WAN 1300 + Soil Probe',
      sector: 'Ridge Crest Sector B',
      waterCm: 41.2,
      tempC: 26.4,
      humidityPct: 96.2,
      pressureHpa: 993.8,
      rssi: -91,
      snr: 5.2,
    },
  ]);

  const [approvals, setApprovals] = useState<ApprovalItem[]>([
    {
      id: 'apr_evac_01',
      agent: '5. Evacuation Agent',
      category: 'EVACUATION ROUTE',
      title: 'Activate North Ridge Safe Corridor',
      recommendation:
        'Reroute Ward 12 evacuees via Highground Ave toward Central College Shelter. Avoid submerged Riverbank Bridge.',
      status: 'PENDING',
    },
    {
      id: 'apr_rescue_02',
      agent: '6. Rescue Coordination Agent',
      category: 'RESCUE PRIORITY',
      title: 'Dispatch Swift-Water Team to Ward 12',
      recommendation:
        'Prioritise Sector 12 Riverbank (LORA-ESP32-01 at 132.4 cm). Allocate Boat Unit B2 + 12 medical kits.',
      status: 'PENDING',
    },
    {
      id: 'apr_comm_03',
      agent: '8. Communication Agent',
      category: 'COMMUNITY ALERT',
      title: 'Broadcast Multilingual Evacuation Notice',
      recommendation:
        'Send geo-targeted evacuation advisory to Ward 12 & Lowland Market devices and relay via LoRa gateway.',
      status: 'PENDING',
    },
  ]);

  const activeCount = hazards.filter((h) => h.status !== 'RESOLVED').length;

  const agents: AgentNode[] = [
    {
      id: 1,
      name: 'Monitoring Agent',
      responsibility: 'Collect environmental & LoRa data',
      output: `3 ESP32 LoRa nodes online; ${loraNodes[0].nodeId} at ${loraNodes[0].waterCm} cm.`,
      confidence: 97,
      gatedOnHuman: false,
    },
    {
      id: 2,
      name: 'Risk Analysis Agent',
      responsibility: 'Analyse compound disaster risks',
      output: 'Flash-flood risk CRITICAL (994 hPa, 94% humidity).',
      confidence: 94,
      gatedOnHuman: false,
    },
    {
      id: 3,
      name: 'Incident Detection Agent',
      responsibility: 'Identify & validate reports',
      output: `${activeCount} active incidents correlated with sensor telemetry.`,
      confidence: 92,
      gatedOnHuman: false,
    },
    {
      id: 4,
      name: 'Impact Assessment Agent',
      responsibility: 'Estimate affected areas & populations',
      output: 'Estimated 38+ citizens within primary Ward 12 flood zone.',
      confidence: 90,
      gatedOnHuman: false,
    },
    {
      id: 5,
      name: 'Evacuation Agent',
      responsibility: 'Recommend safer evacuation routes',
      output: 'North Ridge Corridor staged for human commander sign-off.',
      confidence: 93,
      gatedOnHuman: true,
    },
    {
      id: 6,
      name: 'Rescue Coordination Agent',
      responsibility: 'Prioritise rescue requests',
      output: 'Ward 12 Riverbank ranked #1 priority (urgency 9.1/10).',
      confidence: 95,
      gatedOnHuman: true,
    },
    {
      id: 7,
      name: 'Resource Allocation Agent',
      responsibility: 'Allocate teams, vehicles & supplies',
      output: '6 teams, 9 vehicles, 145 med kits, 620 food/water packs tracked.',
      confidence: 91,
      gatedOnHuman: true,
    },
    {
      id: 8,
      name: 'Communication Agent',
      responsibility: 'Coordinate alerts & notifications',
      output: 'Ward 12 multilingual alert queued for human release.',
      confidence: 96,
      gatedOnHuman: true,
    },
    {
      id: 9,
      name: 'Situation Reporting Agent',
      responsibility: 'Generate live reports & summaries',
      output: 'Live SITREP compiled for Human-Controlled Command Dashboard.',
      confidence: 95,
      gatedOnHuman: false,
    },
  ];

  const simulateLoraPacket = () => {
    setLoraNodes((prev) =>
      prev.map((n, idx) =>
        idx === 0
          ? {
              ...n,
              waterCm: Number(Math.min(185, n.waterCm + 4.2).toFixed(1)),
              rssi: -76,
              snr: 8.9,
            }
          : n
      )
    );
  };

  const handleDecision = (id: string, status: 'APPROVED' | 'REJECTED') => {
    setApprovals((prev) => prev.map((a) => (a.id === id ? { ...a, status } : a)));
  };

  const pendingCount = approvals.filter((a) => a.status === 'PENDING').length;

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: '20px' }}>
      {/* Orchestrator Summary Header */}
      <div
        style={{
          padding: '20px',
          borderRadius: '16px',
          background: 'linear-gradient(135deg, #0f172a, #1e293b)',
          color: '#ffffff',
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          flexWrap: 'wrap',
          gap: '16px',
        }}
      >
        <div>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '6px' }}>
            <Cpu size={18} color="#38bdf8" />
            <span style={{ fontSize: '11px', fontWeight: 800, letterSpacing: '0.08em', color: '#38bdf8' }}>
              FALCON CENTRAL AI ORCHESTRATOR • 12 SPECIALIZED AGENTS
            </span>
          </div>
          <h2 style={{ margin: 0, fontSize: '20px', fontWeight: 700 }}>
            Human-Controlled Disaster Command &amp; LoRa Gateway
          </h2>
          <p style={{ margin: '6px 0 0', fontSize: '13px', color: '#cbd5e1' }}>
            AI recommendations never auto-dispatch teams or declare routes safe without authorised human approval.
          </p>
        </div>

        <div style={{ display: 'flex', gap: '10px', alignItems: 'center' }}>
          <span
            style={{
              padding: '6px 12px',
              borderRadius: '999px',
              fontSize: '12px',
              fontWeight: 700,
              background: pendingCount > 0 ? 'rgba(245, 158, 11, 0.2)' : 'rgba(16, 185, 129, 0.2)',
              color: pendingCount > 0 ? '#fbbf24' : '#34d399',
            }}
          >
            {pendingCount} Pending Human Approval
          </span>
          <button
            onClick={simulateLoraPacket}
            style={{
              display: 'flex',
              alignItems: 'center',
              gap: '6px',
              padding: '8px 14px',
              borderRadius: '10px',
              border: '1px solid rgba(255,255,255,0.2)',
              background: 'rgba(255,255,255,0.1)',
              color: '#fff',
              cursor: 'pointer',
              fontSize: '12px',
              fontWeight: 600,
            }}
          >
            <RefreshCw size={14} /> Simulate LoRa RF Packet
          </button>
        </div>
      </div>

      {/* Human-in-the-Loop Approval Queue */}
      <div className="panel-card" style={{ padding: '18px' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '14px' }}>
          <ShieldCheck size={18} color="#f59e0b" />
          <h3 style={{ margin: 0, fontSize: '15px', fontWeight: 700 }}>
            Human Approval Queue (Critical Decisions)
          </h3>
        </div>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(280px, 1fr))', gap: '12px' }}>
          {approvals.map((item) => (
            <div
              key={item.id}
              style={{
                padding: '14px',
                borderRadius: '12px',
                border: '1px solid var(--border-color, #e2e8f0)',
                display: 'flex',
                flexDirection: 'column',
                justifyContent: 'space-between',
                gap: '10px',
              }}
            >
              <div>
                <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '11px', opacity: 0.75 }}>
                  <span>{item.agent}</span>
                  <strong>{item.status}</strong>
                </div>
                <div style={{ fontWeight: 700, fontSize: '14px', marginTop: '6px' }}>{item.title}</div>
                <p style={{ fontSize: '12px', opacity: 0.85, margin: '6px 0 0' }}>{item.recommendation}</p>
              </div>
              {item.status === 'PENDING' && (
                <div style={{ display: 'flex', gap: '8px' }}>
                  <button
                    onClick={() => handleDecision(item.id, 'REJECTED')}
                    style={{
                      flex: 1,
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      gap: '6px',
                      padding: '8px',
                      borderRadius: '8px',
                      border: '1px solid #ef4444',
                      background: 'transparent',
                      color: '#ef4444',
                      cursor: 'pointer',
                      fontWeight: 600,
                      fontSize: '12px',
                    }}
                  >
                    <XCircle size={14} /> Reject
                  </button>
                  <button
                    onClick={() => handleDecision(item.id, 'APPROVED')}
                    style={{
                      flex: 1,
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      gap: '6px',
                      padding: '8px',
                      borderRadius: '8px',
                      border: 'none',
                      background: '#059669',
                      color: '#ffffff',
                      cursor: 'pointer',
                      fontWeight: 600,
                      fontSize: '12px',
                    }}
                  >
                    <CheckCircle2 size={14} /> Approve
                  </button>
                </div>
              )}
            </div>
          ))}
        </div>
      </div>

      {/* LoRa ESP32 Offline Telemetry Nodes */}
      <div className="panel-card" style={{ padding: '18px' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '14px' }}>
          <Radio size={18} color="#0d9488" />
          <h3 style={{ margin: 0, fontSize: '15px', fontWeight: 700 }}>
            ESP32 LoRa Sensor Nodes &amp; Offline Gateway
          </h3>
        </div>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(260px, 1fr))', gap: '12px' }}>
          {loraNodes.map((node) => (
            <div
              key={node.nodeId}
              style={{
                padding: '14px',
                borderRadius: '12px',
                border: node.waterCm >= 110 ? '1px solid #dc2626' : '1px solid var(--border-color, #e2e8f0)',
              }}
            >
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <strong style={{ fontSize: '13px' }}>{node.nodeId}</strong>
                {node.waterCm >= 110 && (
                  <span style={{ display: 'inline-flex', alignItems: 'center', gap: '4px', color: '#dc2626', fontSize: '11px', fontWeight: 700 }}>
                    <AlertTriangle size={12} /> FLOOD THRESHOLD
                  </span>
                )}
              </div>
              <div style={{ fontSize: '12px', opacity: 0.75, marginTop: '2px' }}>{node.sector}</div>
              <div style={{ fontSize: '11px', opacity: 0.6, marginBottom: '10px' }}>
                {node.hardware} • RSSI {node.rssi} dBm • SNR {node.snr} dB
              </div>
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(4, 1fr)', gap: '6px', textAlign: 'center', fontSize: '12px' }}>
                <div><strong>{node.waterCm} cm</strong><div style={{ fontSize: '10px', opacity: 0.7 }}>Water</div></div>
                <div><strong>{node.tempC}°C</strong><div style={{ fontSize: '10px', opacity: 0.7 }}>Temp</div></div>
                <div><strong>{node.humidityPct}%</strong><div style={{ fontSize: '10px', opacity: 0.7 }}>Humid</div></div>
                <div><strong>{node.pressureHpa}</strong><div style={{ fontSize: '10px', opacity: 0.7 }}>hPa</div></div>
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* 12-Agent Falcon Architecture Matrix */}
      <div className="panel-card" style={{ padding: '18px' }}>
        <div style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '14px' }}>
          <Truck size={18} color="#2563eb" />
          <h3 style={{ margin: 0, fontSize: '15px', fontWeight: 700 }}>
            Nine-Agent Architecture Status
          </h3>
        </div>
        <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(250px, 1fr))', gap: '12px' }}>
          {agents.map((agent) => (
            <div
              key={agent.id}
              style={{
                padding: '12px',
                borderRadius: '12px',
                border: '1px solid var(--border-color, #e2e8f0)',
              }}
            >
              <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '12px', fontWeight: 700 }}>
                <span>{agent.id}. {agent.name}</span>
                <span style={{ color: agent.gatedOnHuman ? '#d97706' : '#059669' }}>
                  {agent.confidence}%
                </span>
              </div>
              <div style={{ fontSize: '11px', opacity: 0.7, marginTop: '2px' }}>{agent.responsibility}</div>
              <div style={{ fontSize: '12px', marginTop: '8px' }}>{agent.output}</div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
