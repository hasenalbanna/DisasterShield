# DisasterShield: AI-Driven Disaster Response & Hazard Management Platform

[![Judges Evaluation Runbook](https://img.shields.io/badge/Judges%20Runbook-60s%20Quick%20Start-success.svg?style=for-the-badge)](JUDGES_RUNBOOK.md)
[![Competition Dossier](https://img.shields.io/badge/Competition%20Dossier-v6.5%20Master%20Document-crimson.svg?style=for-the-badge)](docs/COMPETITION_MASTER_DOSSIER.md)
[![Flutter](https://img.shields.io/badge/Flutter-3.35+-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20FreeTier%20DB-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)

> 🏆 **Attention Judges & Evaluators**:
> For the 60-second quick start across Web, Android, Desktop, and Admin Console, plus feature evaluation checklist, see the **[Official Judges' Runbook (JUDGES_RUNBOOK.md)](JUDGES_RUNBOOK.md)**.
> For the complete humanitarian problem statement, life-critical architectural rationale, and 25+ feature breakdown, see **[docs/COMPETITION_MASTER_DOSSIER.md](docs/COMPETITION_MASTER_DOSSIER.md)**.

**DisasterShield** is an AI-automated disaster response and urban hazard management ecosystem designed to bridge frontline citizens, field response units, and municipal command centers with sub-second situational awareness.

---

## 🏛 Ecosystem Architecture

```
                                 [Citizen Mobile App (Flutter)]
                                                │
                                                ▼
                             [Firebase Cloud Functions / AI Layer]
                                                │
                                                ▼
                                    [Hazard Aggregator AI]
                                                │
    ┌───────────────────────┬───────────────────┴───────────────────┬───────────────────────┐
    ▼                       ▼                                       ▼                       ▼
[Need More Info]        [Published]                            [Area Alert]            [Council Ticket]
    │                       │                                       │                       │
    ▼                       ▼                                       ▼                       ▼
[Control Dashboard]  [Field Crew App]                         [Relief Desk]           [Admin Web Console]
```

---

## 📁 Repository Structure Blueprint

```
DisasterShield/
├── docs/
│   └── master_engineering_spec.md       # Master Engineering Specification v6.0
├── apps/
│   ├── mobile/                          # Flutter Mobile Client (Citizen & Field Crew)
│   │   ├── lib/
│   │   │   ├── core/                    # Theme, constants, networking, errors
│   │   │   ├── features/
│   │   │   │   ├── map/                 # Screen 1: Live Hazard Map (5km radius, geo-queries)
│   │   │   │   ├── incident_reporter/   # Screen 2: Incident Reporter (Camera, EXIF, AI check)
│   │   │   │   ├── voice_sos/           # Screen 3: Voice Emergency & SOS (wake-word, speech-to-intent)
│   │   │   │   ├── case_tracker/        # Screen 4: Active Case & Alert Tracker (Firestore listeners)
│   │   │   │   └── profile/             # Screen 5: Profile, Safety Guidelines & Offline Cache
│   │   │   └── main.dart
│   │   └── pubspec.yaml
│   └── web_admin/                       # Web Admin & Command Dashboard (React / Vite)
│       ├── src/
│       │   ├── components/              # Live Map, Hazard Triage Table, Relief Desk
│       │   ├── pages/                   # Control Dashboard, Verification Hub, Ticket Manager
│       │   └── App.tsx
│       └── package.json
├── backend/
│   ├── functions/                       # Firebase Cloud Functions (TypeScript)
│   │   ├── src/
│   │   │   ├── ai/                      # Image AI, Weather Cross-Check, DBSCAN Clustering
│   │   │   ├── triggers/                # onHazardCreated, onSosTriggered, onHazardStatusUpdated
│   │   │   └── index.ts
│   │   └── package.json
│   ├── firestore.rules                  # Role-based Firestore Security Rules
│   ├── storage.rules                    # Media & verification photo rules
│   └── firebase.json
└── README.md
```

---

## 🛣️ 10-Phase Implementation Roadmap

The full project is structured into **10 modular phases** designed for sequential, production-grade delivery:

| Phase | Focus Area | Deliverables |
| :--- | :--- | :--- |
| **Phase 1** | **Scaffolding & Tooling** | Monorepo layout, toolchains, package configs |
| **Phase 2** | **Database & Security** | Firestore schemas, RBAC rules, Storage security |
| **Phase 3** | **Cloud Functions & AI Engine** | 5-stage AI pipeline, DBSCAN clustering, risk formula |
| **Phase 4** | **Flutter Core & Architecture** | Clean Architecture, Riverpod, high-contrast UI, SQLite |
| **Phase 5** | **Mobile Screen 1: Live Map** | 5km geo-query streaming, vector maps, risk overlays |
| **Phase 6** | **Mobile Screen 2: Incident Reporter** | Camera viewfinder, EXIF extractor, offline upload queue |
| **Phase 7** | **Mobile Screens 3, 4, 5: SOS & Offline** | Crimson SOS, speech-to-intent, case tracker, offline cache |
| **Phase 8** | **Web Admin: Command Dashboard** | Geospatial command center, heatmaps, live triage panel |
| **Phase 9** | **Web Admin: Aggregator AI & Relief** | 4-channel automated routing, council tickets, relief desk |
| **Phase 10** | **Hardening, Chaos Testing & Launch** | Network resilience tests, anti-spam, production deployment |

👉 Read the full technical specifications for each phase in [docs/10_PHASE_ROADMAP.md](docs/10_PHASE_ROADMAP.md).

---

## ⚡ Core Modules & Features

1. **Mobile Application (Flutter)**
   - **Screen 1: Live Hazard Map:** Interactive vector map with 5km real-time geo-clustering, dynamic risk scoring ($Risk(u) = w_1 R_{type} + w_2 P_{risk} + w_3 Water_{trend}$), and weather tickers.
   - **Screen 2: Automated Incident Reporter:** Camera viewfinder with EXIF capture, category tagging, on-device Image & Location AI verification.
   - **Screen 3: Voice Emergency & SOS:** Crimson quick-trigger button, offline speech-to-intent recognition, and priority dispatch.
   - **Screen 4: Active Case & Ward Tracker:** Real-time lifecycle tracking (*Pending Verification* -> *Published* -> *Dispatched* -> *Resolved*).
   - **Screen 5: Profile, Guidelines & Offline Cache:** SQLite persistent storage, offline vector map tiles, and evacuation shelter capacity.

2. **Command & Admin Dashboard (Web)**
   - **Geospatial Control Room:** Live incident heatmap, clustering visualization, and ward boundary filtering.
   - **Hazard Aggregator AI Console:** Automated 4-channel routing (*Need Info*, *Published*, *Area Alert*, *Council Ticket*).
   - **Relief Desk & Crew Dispatch:** Field crew assignment, telemetry tracking, and relief shelter capacity monitors.

3. **Backend & AI Pipeline (Firebase)**
   - **Image AI & Location Matcher:** Validates photos and EXIF against claimed GPS coordinates.
   - **Weather AI & DBSCAN Clustering:** Correlates rainfall/river gauges and clusters reports within 200m / 3h.
   - **Automated Work Orders & Alerts:** Generates council tickets and triggers geofenced FCM push alerts.

---

## 🤖 13 AI Features (9 ATLAS Agents + 4 Core AI Engines)

### 9 ATLAS Coordination Agents (`apps/mobile/lib/features/atlas/`)
1. **Monitoring Agent** — Collects environmental & ESP32 LoRa sensor telemetry.
2. **Risk Analysis Agent** — Analyses compound flood & landslide risk levels.
3. **Incident Detection Agent** — Validates citizen & sensor emergency reports.
4. **Impact Assessment Agent** — Estimates affected perimeters and at-risk populations.
5. **Evacuation Agent** — Recommends safer evacuation routes (human-approved).
6. **Rescue Coordination Agent** — Prioritises rescue requests by urgency.
7. **Resource Allocation Agent** — Tracks teams, vehicles, medical kits, food/water & shelters.
8. **Communication Agent** — Coordinates multilingual alerts across teams & communities.
9. **Situation Reporting Agent** — Generates live SITREPs for the Command Dashboard.

### 4 Core Citizen & Backend AI Engines
10. **Falcon Voice AI + Gemini Crisis NLU** (`falcon_voice_assistant_service.dart`, `gemini_crisis_service.dart`) — Hands-free wake-word & distress speech-to-intent (Gemini 1.5 Flash + offline on-device NLU fallback).
11. **Image & Location Verification AI** (`backend/functions/src/ai/imageAi.ts`, `locationAi.ts`) — Validates hazard photos and EXIF against GPS coordinates.
12. **Weather Cross-Check & DBSCAN Clustering AI** (`weatherAi.ts`, `clusterAi.ts`) — Correlates weather/rainfall data and clusters nearby reports.
13. **Hazard Aggregator, Risk Scoring & Anti-Spam AI** (`hazardAggregator.ts`, `riskScoring.ts`, `antiSpamEngine.ts`) — Scores urgency, filters spam, and automates 4-channel routing.

---

## 🌊 Sri Lanka High-Risk Flood Basins & Weather Prediction Datasets

DisasterShield's `LiveWeatherCard` ([open_meteo_weather_service.dart](apps/mobile/lib/core/services/open_meteo_weather_service.dart)) connects directly to the **Open-Meteo Live Forecast API** (no API key required, powered by **ERA5 / ECMWF** models) and correlates 24-hour rainfall & atmospheric pressure against Sri Lanka's 5 highest-risk flood river basins:

| River Basin | High-Risk Districts | Monsoon Peak | Historical Flood Profile |
| :--- | :--- | :--- | :--- |
| **Kelani Ganga Basin** | Colombo, Gampaha, Kaduwela | South-West Monsoon (May–Sep) | CRITICAL — Dense urban floodplain inundation |
| **Kalu Ganga Basin** | Ratnapura, Kalutara, Horana | South-West Monsoon (May–Sep) | CRITICAL — Flash flood & landslide corridor |
| **Gin Ganga Basin** | Galle, Baddegama, Thawalama | South-West & Inter-Monsoon | HIGH — Lowland & coastal flood plain |
| **Nilwala Ganga Basin** | Matara, Akuressa, Thihagoda | South-West & North-East Monsoon | HIGH — Agricultural & urban basin overflow |
| **Mahaweli Ganga Basin** | Kandy, Polonnaruwa, Trincomalee | North-East Monsoon (Nov–Feb) | HIGH — Spillway & downstream delta flooding |

### Open Datasets for Weather, Climate & Sri Lanka Flood Modeling
* **DesInventar Sri Lanka** ([desinventar.lk](https://www.desinventar.lk)) — Historical flood & landslide loss/damage records down to Divisional Secretariat (DSD) & Grama Niladhari (GN) level.
* **Disaster Management Centre (DMC) Sri Lanka** ([dmc.gov.lk](https://www.dmc.gov.lk)) — Official flood inundation maps and river gauging water-level bulletins.
* **Humanitarian Data Exchange (HDX)** ([data.humdata.org](https://data.humdata.org/)) — Sri Lanka watershed/river boundaries & UNOSAT satellite floodwater footprints.
* **Open-Meteo API** ([open-meteo.com](https://open-meteo.com/)) — Live weather, ERA5/ERA5-Land historical weather, and CMIP6 climate projections (wired live into the app).
* **CHIRPS (UC Santa Barbara / USGS)** — 0.05° (~5 km) daily rainfall dataset (1981–present) for flash-flood & drought modeling.
* **NOAA Climate Data Online (CDO)** — ENSO & Indian Ocean Dipole (IOD) indices for seasonal monsoon severity forecasting.

---

## 📖 Complete Specification

The definitive technical specification is documented in [docs/master_engineering_spec.md](file:///e:/1.PROFESSIONAL%20APPLICATIONS/DisasterShield/docs/master_engineering_spec.md).
