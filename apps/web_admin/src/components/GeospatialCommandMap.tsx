import React, { useEffect, useRef, useState } from 'react';
import L from 'leaflet';
import { 
  Layers, 
  AlertTriangle, 
  Cpu, 
  Truck, 
  ShieldCheck, 
  Clock, 
  Radio, 
  Eye, 
  X,
  Crosshair
} from 'lucide-react';
import type { HazardDocument } from '../types/models';

interface GeospatialCommandMapProps {
  hazards: HazardDocument[];
  theme: 'light' | 'dark';
  onSelectHazard: (hazard: HazardDocument) => void;
  selectedHazard: HazardDocument | null;
  onOpenDispatchModal: (hazard: HazardDocument) => void;
  onStatusChange: (hazardId: string, status: HazardDocument['status']) => Promise<void>;
}

// Metropolitan Center Coordinates (Colombo / Municipal HQ)
const DEFAULT_CENTER: [number, number] = [6.9271, 79.8612];

// Standby Field Crew Positions
const CREW_LOCATIONS = [
  { id: 'crew_north_04', name: 'Crew North 04', coords: [6.9480, 79.8630] as [number, number], status: 'Standby' },
  { id: 'crew_south_02', name: 'Crew South 02', coords: [6.8920, 79.8700] as [number, number], status: 'Standby' },
  { id: 'boat_unit_01', name: 'Rapid Boat Unit 01', coords: [6.9380, 79.8820] as [number, number], status: 'Standby' },
];

export const GeospatialCommandMap: React.FC<GeospatialCommandMapProps> = ({
  hazards,
  theme,
  onSelectHazard,
  selectedHazard,
  onOpenDispatchModal,
  onStatusChange,
}) => {
  const mapContainerRef = useRef<HTMLDivElement>(null);
  const mapInstanceRef = useRef<L.Map | null>(null);
  const tileLayerRef = useRef<L.TileLayer | null>(null);
  const markersLayerRef = useRef<L.LayerGroup | null>(null);
  const heatLayerRef = useRef<L.LayerGroup | null>(null);
  const geofenceLayerRef = useRef<L.Circle | null>(null);

  const [showHeatmap, setShowHeatmap] = useState<boolean>(true);
  const [showCrewMarkers, setShowCrewMarkers] = useState<boolean>(true);
  const [selectedRadiusKm, setSelectedRadiusKm] = useState<number>(5);

  // Initialize Map
  useEffect(() => {
    if (!mapContainerRef.current || mapInstanceRef.current) return;

    const map = L.map(mapContainerRef.current, {
      center: DEFAULT_CENTER,
      zoom: 13,
      zoomControl: false,
    });

    L.control.zoom({ position: 'bottomright' }).addTo(map);

    const markersGroup = L.layerGroup().addTo(map);
    const heatGroup = L.layerGroup().addTo(map);

    markersLayerRef.current = markersGroup;
    heatLayerRef.current = heatGroup;
    mapInstanceRef.current = map;

    return () => {
      map.remove();
      mapInstanceRef.current = null;
    };
  }, []);

  // Update Tile Layer when theme changes
  useEffect(() => {
    const map = mapInstanceRef.current;
    if (!map) return;

    if (tileLayerRef.current) {
      map.removeLayer(tileLayerRef.current);
    }

    const tileUrl = theme === 'dark'
      ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
      : 'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png';

    const newTileLayer = L.tileLayer(tileUrl, {
      attribution: '&copy; <a href="https://carto.com/">CARTO</a> &copy; OpenStreetMap contributors',
      maxZoom: 19,
      subdomains: 'abcd',
    }).addTo(map);

    tileLayerRef.current = newTileLayer;
  }, [theme]);

  // Update Radius Geofence Circle
  useEffect(() => {
    const map = mapInstanceRef.current;
    if (!map) return;

    if (geofenceLayerRef.current) {
      map.removeLayer(geofenceLayerRef.current);
    }

    if (selectedRadiusKm > 0) {
      const circle = L.circle(DEFAULT_CENTER, {
        radius: selectedRadiusKm * 1000,
        color: theme === 'dark' ? '#525252' : '#9CA3AF',
        dashArray: '4, 8',
        weight: 1.5,
        fillColor: theme === 'dark' ? '#FFFFFF' : '#000000',
        fillOpacity: 0.02,
      }).addTo(map);
      geofenceLayerRef.current = circle;
    }
  }, [selectedRadiusKm, theme]);

  // Update Hazard Pins, Crew Pins, and Heatmap Layers
  useEffect(() => {
    const map = mapInstanceRef.current;
    const markersGroup = markersLayerRef.current;
    const heatGroup = heatLayerRef.current;
    if (!map || !markersGroup || !heatGroup) return;

    markersGroup.clearLayers();
    heatGroup.clearLayers();

    // 1. Render Heatmap circles if enabled
    if (showHeatmap) {
      hazards.forEach((hazard) => {
        const isFlood = hazard.isFloodZone || hazard.category === 'SEVERE_FLOOD';
        const isRedZone = hazard.isRedZone || hazard.category === 'POWER_HAZARD' || hazard.category === 'BLOCKED_ROAD' || hazard.category === 'LANDSLIDE';
        const count = hazard.peopleAtRiskCount ?? (isFlood ? 38 : 22);
        const radius = hazard.affectedRadiusMeters ?? (isFlood ? 450 : 300);

        const zoneColor = isFlood ? '#0284C7' : isRedZone ? '#DC2626' : '#F59E0B';
        const label = isFlood ? `🌊 Flood Area • 👥 ${count} in zone` : `⚠️ Red Zone • 👥 ${count} in zone`;

        // Perimeter Danger Zone Circle
        const dangerCircle = L.circle([hazard.coordinates.latitude, hazard.coordinates.longitude], {
          radius: radius,
          color: zoneColor,
          weight: 2.2,
          fillColor: zoneColor,
          fillOpacity: theme === 'dark' ? 0.28 : 0.18,
        }).addTo(heatGroup);

        dangerCircle.bindTooltip(label, {
          permanent: false,
          direction: 'top',
          className: 'zone-tooltip',
        });
      });

      // Evacuation Corridor Route Layer (Safe bypass corridor)
      L.polyline([
        [6.9271, 79.8612],
        [6.9310, 79.8650],
        [6.9350, 79.8690],
        [6.9390, 79.8730],
      ], {
        color: '#10B981',
        weight: 4,
        dashArray: '6, 6',
      }).bindPopup('<strong>Safe Evacuation Route</strong><br/>Bypasses Flood Sector 4B and Landslide Pass to High Ground Haven.').addTo(heatGroup);

      // High Ground Haven Shelter Pin
      const havenIcon = L.divIcon({
        className: 'haven-pin-container',
        html: `
          <div style="display: flex; flex-direction: column; align-items: center;">
            <div style="background: #10B981; color: #000; padding: 2px 6px; border-radius: 6px; font-size: 9px; font-weight: 900; white-space: nowrap; border: 1px solid white;">
              🏫 HAVEN SHELTER (+42m)
            </div>
            <div style="width: 26px; height: 26px; border-radius: 50%; background: #10B981; color: white; display: flex; align-items: center; justify-content: center; font-size: 13px; border: 2px solid white; box-shadow: 0 2px 8px rgba(0,0,0,0.3);">
              🛡️
            </div>
          </div>
        `,
        iconSize: [120, 44],
        iconAnchor: [60, 44],
      });
      L.marker([6.9390, 79.8730], { icon: havenIcon })
        .bindPopup('<strong>Central Community High School Haven</strong><br/>High Ground (+42m)<br/>Capacity: 420/600 (Healthy)<br/>Medical Triage Active')
        .addTo(heatGroup);

      // Drone Recon Aerial Surveyor
      const droneIcon = L.divIcon({
        className: 'drone-pin-container',
        html: `
          <div style="display: flex; flex-direction: column; align-items: center;">
            <div style="background: #6366F1; color: white; padding: 2px 6px; border-radius: 6px; font-size: 9px; font-weight: 800; white-space: nowrap; box-shadow: 0 0 10px #6366F1;">
              🚁 Drone Recon Alpha (120m AGL)
            </div>
            <div style="width: 24px; height: 24px; border-radius: 50%; background: #0F172A; border: 2px solid #6366F1; display: flex; align-items: center; justify-content: center; font-size: 12px; margin-top: 2px;">
              📡
            </div>
          </div>
        `,
        iconSize: [140, 40],
        iconAnchor: [70, 40],
      });
      L.marker([6.9330, 79.8640], { icon: droneIcon })
        .bindPopup('<strong>Autonomous Drone Recon Unit Alpha</strong><br/>Live 4K IR Thermal Stream Active<br/>Altitude: 120m • Battery: 78%<br/>Patrolling Riverbank Sector 4B')
        .addTo(heatGroup);
    }

    // 2. Render Hazard Pins with Citizen Count Badges
    hazards.forEach((h) => {
      const isCritical = (h.aiAnalysis?.urgencyScore ?? 0) >= 7.5 || h.status === 'AREA_ALERT';
      const isSelected = selectedHazard?.hazardId === h.hazardId;
      const isDark = theme === 'dark';
      const isFlood = h.isFloodZone || h.category === 'SEVERE_FLOOD';
      const count = h.peopleAtRiskCount ?? (isFlood ? 38 : 22);

      const pinBg = isFlood ? '#0284C7' : isCritical ? '#DC2626' : isDark ? '#FFFFFF' : '#000000';
      const pinText = isCritical || isFlood ? '#FFFFFF' : isDark ? '#000000' : '#FFFFFF';
      const pulseRing = isCritical ? `<div class="radar-pulse-ring"></div>` : '';

      const iconHtml = `
        <div class="custom-hazard-marker ${isSelected ? 'marker-selected' : ''}" style="display: flex; flex-direction: column; align-items: center;">
          <div style="
            background: ${pinBg};
            color: #fff;
            padding: 2px 5px;
            border-radius: 5px;
            font-size: 9px;
            font-weight: 800;
            white-space: nowrap;
            margin-bottom: 2px;
            box-shadow: 0 2px 6px rgba(0,0,0,0.4);
            border: 1px solid rgba(255,255,255,0.4);
          ">
            👥 ${count} in zone
          </div>
          <div style="position: relative;">
            ${pulseRing}
            <div style="
              width: 32px;
              height: 32px;
              border-radius: 50%;
              background-color: ${pinBg};
              color: ${pinText};
              display: flex;
              align-items: center;
              justify-content: center;
              font-weight: 800;
              font-size: 11px;
              border: 2px solid ${isDark ? '#000000' : '#FFFFFF'};
              box-shadow: 0 4px 10px rgba(0,0,0,0.35);
              cursor: pointer;
              position: relative;
              z-index: 10;
            ">
              ${h.category === 'SEVERE_FLOOD' ? '🌊' : h.category === 'POWER_HAZARD' ? '⚡' : h.category === 'FALLEN_TREE' ? '🌲' : '⚠️'}
            </div>
          </div>
        </div>
      `;

      const marker = L.marker([h.coordinates.latitude, h.coordinates.longitude], {
        icon: L.divIcon({
          className: 'hazard-pin-container',
          html: iconHtml,
          iconSize: [90, 52],
          iconAnchor: [45, 42],
        }),
      });

      marker.on('click', () => {
        onSelectHazard(h);
      });

      marker.addTo(markersGroup);
    });

    // 3. Render Citizen Live Location & Nearby Peers with Human Face Avatars
    const citizenUserIcon = L.divIcon({
      className: 'citizen-user-pin',
      html: `
        <div style="display: flex; flex-direction: column; align-items: center;">
          <div style="background: #10B981; color: white; padding: 2px 6px; border-radius: 6px; font-size: 9px; font-weight: 800; white-space: nowrap; box-shadow: 0 2px 6px rgba(0,0,0,0.3); border: 1px solid white;">
            👤 Hasen (Live GPS)
          </div>
          <div style="width: 34px; height: 34px; border-radius: 50%; background: #0F172A; border: 2.5px solid #10B981; display: flex; align-items: center; justify-content: center; font-size: 18px; margin-top: 2px; box-shadow: 0 0 14px #10B981;">
            🧔
          </div>
        </div>
      `,
      iconSize: [110, 50],
      iconAnchor: [55, 45],
    });
    L.marker([6.9271, 79.8612], { icon: citizenUserIcon })
      .bindPopup('<strong>Hasen (Citizen Mobile App)</strong><br/>Battery: 88% • Signal: Strong<br/>Live GPS: 6.9271° N, 79.8612° E')
      .addTo(markersGroup);

    // Peer: Sarah (Sister)
    const sarahIcon = L.divIcon({
      className: 'peer-pin',
      html: `
        <div style="display: flex; flex-direction: column; align-items: center;">
          <div style="background: #2563EB; color: white; padding: 1px 5px; border-radius: 5px; font-size: 8px; font-weight: 800; white-space: nowrap;">
            👩 Sarah (Sister)
          </div>
          <div style="width: 26px; height: 26px; border-radius: 50%; background: #0F172A; border: 2px solid #2563EB; display: flex; align-items: center; justify-content: center; font-size: 14px; margin-top: 1px;">
            👩
          </div>
        </div>
      `,
      iconSize: [80, 42],
      iconAnchor: [40, 38],
    });
    L.marker([6.9306, 79.8584], { icon: sarahIcon })
      .bindPopup('<strong>Sarah (Family Peer)</strong><br/>Status: Sheltering in Place<br/>Battery: 74%')
      .addTo(markersGroup);

    // 4. Render Standby Field Crew Pins
    if (showCrewMarkers) {
      CREW_LOCATIONS.forEach((crew) => {
        const crewIconHtml = `
          <div style="
            width: 28px;
            height: 28px;
            border-radius: 6px;
            background-color: #10B981;
            color: #FFFFFF;
            display: flex;
            align-items: center;
            justify-content: center;
            font-size: 13px;
            border: 2px solid #FFFFFF;
            box-shadow: 0 2px 8px rgba(0,0,0,0.25);
            cursor: pointer;
          " title="${crew.name} (${crew.status})">
            🚒
          </div>
        `;

        const crewMarker = L.marker(crew.coords, {
          icon: L.divIcon({
            className: 'crew-pin-container',
            html: crewIconHtml,
            iconSize: [28, 28],
            iconAnchor: [14, 14],
          }),
        });

        crewMarker.bindPopup(`
          <div style="font-family: inherit; font-size: 12px; padding: 4px;">
            <strong>${crew.name}</strong><br/>
            <span style="color: #10B981; font-weight: 600;">Status: Standby Unit</span><br/>
            <span style="font-size: 10px; color: #666;">Ready for immediate dispatch</span>
          </div>
        `);

        crewMarker.addTo(markersGroup);
      });
    }
  }, [hazards, showHeatmap, showCrewMarkers, selectedHazard, theme, onSelectHazard]);

  // Center map on selected hazard
  const handleRecenter = (lat: number, lng: number) => {
    mapInstanceRef.current?.flyTo([lat, lng], 15, { duration: 1.2 });
  };

  const handleResetView = () => {
    mapInstanceRef.current?.flyTo(DEFAULT_CENTER, 13, { duration: 1 });
  };

  return (
    <div style={{ position: 'relative', width: '100%', height: 'calc(100vh - 120px)', borderRadius: '12px', overflow: 'hidden', border: '1px solid var(--border-subtle)' }}>
      {/* Map Container */}
      <div ref={mapContainerRef} style={{ width: '100%', height: '100%' }} />

      {/* Top Left Command Telemetry Overlay */}
      <div
        style={{
          position: 'absolute',
          top: '16px',
          left: '16px',
          zIndex: 1000,
          backgroundColor: 'var(--bg-card)',
          color: 'var(--text-primary)',
          padding: '12px 16px',
          borderRadius: '8px',
          border: '1px solid var(--border-subtle)',
          boxShadow: '0 4px 20px rgba(0,0,0,0.15)',
          display: 'flex',
          flexDirection: 'column',
          gap: '8px',
          maxWidth: '300px',
        }}
      >
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between' }}>
          <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
            <Radio style={{ width: '14px', height: '14px', color: '#EF4444' }} className="animate-pulse" />
            <span style={{ fontSize: '12px', fontWeight: 800, textTransform: 'uppercase', letterSpacing: '0.05em' }}>
              Command Radar Live
            </span>
          </div>
          <button
            onClick={handleResetView}
            title="Reset to Metropolitan Center"
            style={{
              background: 'transparent',
              border: 'none',
              color: 'var(--text-secondary)',
              cursor: 'pointer',
              padding: '2px 4px',
            }}
          >
            <Crosshair style={{ width: '14px', height: '14px' }} />
          </button>
        </div>

        <div style={{ display: 'flex', gap: '14px', fontSize: '11px', color: 'var(--text-secondary)' }}>
          <span>Active Pins: <strong>{hazards.length}</strong></span>
          <span>Field Units: <strong>3 Standby</strong></span>
        </div>

        {/* Radius Filter Pills */}
        <div style={{ display: 'flex', alignItems: 'center', gap: '4px', marginTop: '2px' }}>
          <span style={{ fontSize: '10px', color: 'var(--text-muted)', marginRight: '4px' }}>Radius:</span>
          {[1, 3, 5, 10].map((r) => (
            <button
              key={r}
              onClick={() => setSelectedRadiusKm(r)}
              style={{
                padding: '3px 7px',
                borderRadius: '4px',
                fontSize: '10px',
                fontWeight: 700,
                border: '1px solid var(--border-subtle)',
                backgroundColor: selectedRadiusKm === r ? 'var(--btn-bg)' : 'var(--bg-secondary)',
                color: selectedRadiusKm === r ? 'var(--btn-text)' : 'var(--text-secondary)',
                cursor: 'pointer',
              }}
            >
              {r}K
            </button>
          ))}
        </div>
      </div>

      {/* Top Right Map Layers & Toggles */}
      <div
        style={{
          position: 'absolute',
          top: '16px',
          right: '16px',
          zIndex: 1000,
          backgroundColor: 'var(--bg-card)',
          color: 'var(--text-primary)',
          padding: '8px 12px',
          borderRadius: '8px',
          border: '1px solid var(--border-subtle)',
          boxShadow: '0 4px 20px rgba(0,0,0,0.15)',
          display: 'flex',
          alignItems: 'center',
          gap: '12px',
          fontSize: '11px',
        }}
      >
        <label style={{ display: 'flex', alignItems: 'center', gap: '6px', cursor: 'pointer', fontWeight: 600 }}>
          <input
            type="checkbox"
            checked={showHeatmap}
            onChange={(e) => setShowHeatmap(e.target.checked)}
            style={{ accentColor: 'var(--btn-bg)' }}
          />
          <Layers style={{ width: '13px', height: '13px' }} />
          <span>Heatmap Overlay</span>
        </label>

        <span style={{ color: 'var(--border-subtle)' }}>|</span>

        <label style={{ display: 'flex', alignItems: 'center', gap: '6px', cursor: 'pointer', fontWeight: 600 }}>
          <input
            type="checkbox"
            checked={showCrewMarkers}
            onChange={(e) => setShowCrewMarkers(e.target.checked)}
            style={{ accentColor: 'var(--btn-bg)' }}
          />
          <Truck style={{ width: '13px', height: '13px' }} />
          <span>Crew Positions</span>
        </label>
      </div>

      {/* Selected Hazard Inspector Drawer (Slide-Over Card) */}
      {selectedHazard && (
        <div
          style={{
            position: 'absolute',
            bottom: '20px',
            right: '20px',
            width: '380px',
            maxHeight: 'calc(100% - 40px)',
            overflowY: 'auto',
            zIndex: 1000,
            backgroundColor: 'var(--bg-card)',
            color: 'var(--text-primary)',
            borderRadius: '10px',
            border: '1px solid var(--border-subtle)',
            boxShadow: '0 20px 40px rgba(0,0,0,0.3)',
            padding: '18px',
            display: 'flex',
            flexDirection: 'column',
            gap: '14px',
          }}
        >
          {/* Header */}
          <div style={{ display: 'flex', alignItems: 'flex-start', justifyContent: 'space-between' }}>
            <div>
              <div style={{ display: 'flex', alignItems: 'center', gap: '6px', marginBottom: '4px' }}>
                <span style={{ fontSize: '11px', fontWeight: 700, textTransform: 'uppercase', color: '#DC2626' }}>
                  {selectedHazard.category.replace('_', ' ')}
                </span>
                <span style={{ fontSize: '10px', color: 'var(--text-muted)', fontFamily: 'var(--font-mono)' }}>
                  {selectedHazard.hazardId}
                </span>
              </div>
              <h4 style={{ fontSize: '14px', fontWeight: 800, margin: 0 }}>
                {selectedHazard.ward}
              </h4>
            </div>
            <button
              onClick={() => onSelectHazard(null as unknown as HazardDocument)}
              style={{
                background: 'transparent',
                border: 'none',
                color: 'var(--text-secondary)',
                cursor: 'pointer',
                padding: '4px',
              }}
            >
              <X style={{ width: '16px', height: '16px' }} />
            </button>
          </div>

          {/* Media Preview if available */}
          {selectedHazard.mediaUrl && (
            <div style={{ width: '100%', height: '140px', borderRadius: '6px', overflow: 'hidden', border: '1px solid var(--border-subtle)' }}>
              <img
                src={selectedHazard.mediaUrl}
                alt="Hazard scene"
                style={{ width: '100%', height: '100%', objectFit: 'cover' }}
              />
            </div>
          )}

          {/* AI Analysis Grid */}
          <div
            style={{
              padding: '12px',
              borderRadius: '8px',
              backgroundColor: 'var(--bg-secondary)',
              border: '1px solid var(--border-subtle)',
              display: 'flex',
              flexDirection: 'column',
              gap: '8px',
              fontSize: '11px',
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: '6px', fontWeight: 700 }}>
              <Cpu style={{ width: '13px', height: '13px' }} />
              <span>Multi-Layered AI Verification</span>
            </div>

            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '6px', color: 'var(--text-secondary)' }}>
              <div>Urgency Score: <strong style={{ color: 'var(--text-primary)' }}>{selectedHazard.aiAnalysis?.urgencyScore ?? 'N/A'}/10</strong></div>
              <div>AI Confidence: <strong style={{ color: 'var(--text-primary)' }}>{((selectedHazard.aiAnalysis?.imageConfidence ?? 0) * 100).toFixed(0)}%</strong></div>
              <div>Cluster Corroboration: <strong style={{ color: 'var(--text-primary)' }}>{selectedHazard.aiAnalysis?.clusterCount ?? 1} report(s)</strong></div>
              <div>Weather Validated: <strong style={{ color: selectedHazard.aiAnalysis?.weatherSupport ? '#10B981' : 'var(--text-muted)' }}>{selectedHazard.aiAnalysis?.weatherSupport ? 'Supported' : 'Neutral'}</strong></div>
            </div>

            {selectedHazard.aiAnalysis?.reasoning && (
              <p style={{ fontSize: '10px', color: 'var(--text-muted)', margin: '4px 0 0 0', lineHeight: 1.4 }}>
                "{selectedHazard.aiAnalysis.reasoning}"
              </p>
            )}
          </div>

          {/* Reporter Trust & Status */}
          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '11px' }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '4px', color: 'var(--text-secondary)' }}>
              <ShieldCheck style={{ width: '13px', height: '13px', color: '#10B981' }} />
              <span>Trust: <strong>{selectedHazard.reporterTrustScore ?? 92}/100</strong></span>
            </div>
            <div style={{ display: 'flex', alignItems: 'center', gap: '4px', color: 'var(--text-secondary)' }}>
              <Clock style={{ width: '13px', height: '13px' }} />
              <span>{selectedHazard.createdAt.slice(11, 16)} UTC</span>
            </div>
          </div>

          {/* Action Bar */}
          <div style={{ display: 'flex', flexDirection: 'column', gap: '8px', marginTop: '2px' }}>
            <button
              onClick={() => onOpenDispatchModal(selectedHazard)}
              className="btn-primary"
              style={{ width: '100%', justifyContent: 'center' }}
            >
              <Truck style={{ width: '14px', height: '14px' }} />
              <span>Dispatch Field Crew</span>
            </button>

            <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '6px' }}>
              <button
                onClick={() => onStatusChange(selectedHazard.hazardId, 'AREA_ALERT')}
                className="btn-secondary"
                style={{ justifyContent: 'center' }}
              >
                <AlertTriangle style={{ width: '12px', height: '12px', color: '#DC2626' }} />
                <span>Area Alert</span>
              </button>
              <button
                onClick={() => handleRecenter(selectedHazard.coordinates.latitude, selectedHazard.coordinates.longitude)}
                className="btn-secondary"
                style={{ justifyContent: 'center' }}
              >
                <Eye style={{ width: '12px', height: '12px' }} />
                <span>Focus Pin</span>
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
