import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/hazard_model.dart';
import '../../../core/providers/app_providers.dart';

enum AtlasAgentStatus { active, analyzing, awaitingApproval, standby }

enum AtlasApprovalStatus { pending, approved, rejected }

class AtlasAgentState {
  final int id;
  final String name;
  final String role;
  final String latestOutput;
  final double confidence;
  final AtlasAgentStatus status;

  const AtlasAgentState({
    required this.id,
    required this.name,
    required this.role,
    required this.latestOutput,
    required this.confidence,
    required this.status,
  });

  AtlasAgentState copyWith({
    String? latestOutput,
    double? confidence,
    AtlasAgentStatus? status,
  }) {
    return AtlasAgentState(
      id: id,
      name: name,
      role: role,
      latestOutput: latestOutput ?? this.latestOutput,
      confidence: confidence ?? this.confidence,
      status: status ?? this.status,
    );
  }
}

class LoraSensorNode {
  final String nodeId;
  final String hardware;
  final String sector;
  final double waterLevelCm;
  final double temperatureC;
  final double humidityPct;
  final double pressureHpa;
  final int rssiDbm;
  final double snrDb;
  final int batteryPct;
  final DateTime lastPacketAt;

  const LoraSensorNode({
    required this.nodeId,
    required this.hardware,
    required this.sector,
    required this.waterLevelCm,
    required this.temperatureC,
    required this.humidityPct,
    required this.pressureHpa,
    required this.rssiDbm,
    required this.snrDb,
    required this.batteryPct,
    required this.lastPacketAt,
  });

  bool get isFloodThresholdExceeded => waterLevelCm >= 110.0;
}

class AtlasApprovalDecision {
  final String id;
  final String agentName;
  final String category;
  final String title;
  final String recommendation;
  final String impactSummary;
  final AtlasApprovalStatus status;
  final DateTime createdAt;

  const AtlasApprovalDecision({
    required this.id,
    required this.agentName,
    required this.category,
    required this.title,
    required this.recommendation,
    required this.impactSummary,
    this.status = AtlasApprovalStatus.pending,
    required this.createdAt,
  });

  AtlasApprovalDecision copyWith({AtlasApprovalStatus? status}) {
    return AtlasApprovalDecision(
      id: id,
      agentName: agentName,
      category: category,
      title: title,
      recommendation: recommendation,
      impactSummary: impactSummary,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}

class AtlasResourceInventory {
  final int rescueTeamsAvailable;
  final int rescueVehiclesReady;
  final int medicalKits;
  final int foodWaterPacks;
  final int activeShelters;

  const AtlasResourceInventory({
    required this.rescueTeamsAvailable,
    required this.rescueVehiclesReady,
    required this.medicalKits,
    required this.foodWaterPacks,
    required this.activeShelters,
  });
}

class AtlasSystemSnapshot {
  final List<AtlasAgentState> agents;
  final List<LoraSensorNode> loraNodes;
  final List<AtlasApprovalDecision> approvals;
  final AtlasResourceInventory resources;
  final String situationSummary;
  final DateTime lastOrchestratedAt;
  final bool gatewayOnline;

  const AtlasSystemSnapshot({
    required this.agents,
    required this.loraNodes,
    required this.approvals,
    required this.resources,
    required this.situationSummary,
    required this.lastOrchestratedAt,
    this.gatewayOnline = true,
  });

  int get pendingApprovalCount =>
      approvals.where((a) => a.status == AtlasApprovalStatus.pending).length;

  AtlasSystemSnapshot copyWith({
    List<AtlasAgentState>? agents,
    List<LoraSensorNode>? loraNodes,
    List<AtlasApprovalDecision>? approvals,
    AtlasResourceInventory? resources,
    String? situationSummary,
    DateTime? lastOrchestratedAt,
    bool? gatewayOnline,
  }) {
    return AtlasSystemSnapshot(
      agents: agents ?? this.agents,
      loraNodes: loraNodes ?? this.loraNodes,
      approvals: approvals ?? this.approvals,
      resources: resources ?? this.resources,
      situationSummary: situationSummary ?? this.situationSummary,
      lastOrchestratedAt: lastOrchestratedAt ?? this.lastOrchestratedAt,
      gatewayOnline: gatewayOnline ?? this.gatewayOnline,
    );
  }
}

class AtlasOrchestratorNotifier extends Notifier<AtlasSystemSnapshot> {
  @override
  AtlasSystemSnapshot build() {
    final hazards = ref.watch(hazardListProvider);
    return _createSnapshot(hazards);
  }

  AtlasSystemSnapshot _createSnapshot(List<HazardModel> hazards) {
    final now = DateTime.now();
    final activeCount = hazards.where((h) => h.status != 'RESOLVED_SAFE').length;
    final totalAtRisk = hazards.fold<int>(
      0,
      (sum, h) => sum + h.peopleAtRiskCount,
    );

    final nodes = [
      LoraSensorNode(
        nodeId: 'LORA-ESP32-01',
        hardware: 'TTGO ESP32 SX1276 + Ultrasonic',
        sector: 'Ward 12 - Riverbank Bridge',
        waterLevelCm: 132.4,
        temperatureC: 27.8,
        humidityPct: 94.0,
        pressureHpa: 994.2,
        rssiDbm: -78,
        snrDb: 8.5,
        batteryPct: 86,
        lastPacketAt: now.subtract(const Duration(seconds: 18)),
      ),
      LoraSensorNode(
        nodeId: 'LORA-ESP32-02',
        hardware: 'ESP32 LoRa + BMP280 + DHT22',
        sector: 'Lowland Market Square',
        waterLevelCm: 88.0,
        temperatureC: 28.1,
        humidityPct: 91.5,
        pressureHpa: 995.0,
        rssiDbm: -84,
        snrDb: 6.8,
        batteryPct: 79,
        lastPacketAt: now.subtract(const Duration(seconds: 42)),
      ),
      LoraSensorNode(
        nodeId: 'LORA-ESP32-03',
        hardware: 'Arduino MKR WAN 1300 + Soil Probe',
        sector: 'Ridge Crest Sector B',
        waterLevelCm: 41.2,
        temperatureC: 26.4,
        humidityPct: 96.2,
        pressureHpa: 993.8,
        rssiDbm: -91,
        snrDb: 5.2,
        batteryPct: 92,
        lastPacketAt: now.subtract(const Duration(minutes: 1)),
      ),
    ];

    final agents = [
      const AtlasAgentState(
        id: 1,
        name: 'Monitoring Agent',
        role: 'Collect environmental & LoRa sensor data',
        latestOutput: '3 ESP32 LoRa nodes streaming; Ward 12 water at 132.4 cm.',
        confidence: 0.97,
        status: AtlasAgentStatus.active,
      ),
      const AtlasAgentState(
        id: 2,
        name: 'Risk Analysis Agent',
        role: 'Analyse compound flood & landslide risks',
        latestOutput: 'Flash-flood risk CRITICAL (994 hPa, 94% soil saturation).',
        confidence: 0.94,
        status: AtlasAgentStatus.active,
      ),
      AtlasAgentState(
        id: 3,
        name: 'Incident Detection Agent',
        role: 'Identify & validate emergency reports',
        latestOutput: 'Validated $activeCount active citizen & sensor incidents.',
        confidence: 0.92,
        status: AtlasAgentStatus.active,
      ),
      AtlasAgentState(
        id: 4,
        name: 'Impact Assessment Agent',
        role: 'Estimate affected areas & populations',
        latestOutput: '~$totalAtRisk citizens inside active hazard perimeters.',
        confidence: 0.90,
        status: AtlasAgentStatus.active,
      ),
      const AtlasAgentState(
        id: 5,
        name: 'Evacuation Agent',
        role: 'Recommend safer evacuation routes',
        latestOutput: 'Proposed North Ridge Corridor bypassing Ward 12 Bridge.',
        confidence: 0.93,
        status: AtlasAgentStatus.awaitingApproval,
      ),
      const AtlasAgentState(
        id: 6,
        name: 'Rescue Coordination Agent',
        role: 'Prioritise rescue requests by urgency',
        latestOutput: 'Ranked Ward 12 Riverbank #1 (urgency 9.1 / 10).',
        confidence: 0.95,
        status: AtlasAgentStatus.awaitingApproval,
      ),
      const AtlasAgentState(
        id: 7,
        name: 'Resource Allocation Agent',
        role: 'Track teams, vehicles, medical, food & shelters',
        latestOutput: 'Matched Boat Unit B2 & 120 supply packs to Sector 12.',
        confidence: 0.91,
        status: AtlasAgentStatus.awaitingApproval,
      ),
      const AtlasAgentState(
        id: 8,
        name: 'Communication Agent',
        role: 'Coordinate alerts across teams & communities',
        latestOutput: 'Drafted Ward 12 multilingual evacuation advisory.',
        confidence: 0.96,
        status: AtlasAgentStatus.awaitingApproval,
      ),
      AtlasAgentState(
        id: 9,
        name: 'Situation Reporting Agent',
        role: 'Generate live reports & summaries',
        latestOutput: 'Live SITREP #14 compiled for Command Dashboard.',
        confidence: 0.95,
        status: AtlasAgentStatus.active,
      ),
      const AtlasAgentState(
        id: 10,
        name: 'Storm Watch Agent',
        role: 'Track 72h Open-Meteo gusts, rain & pressure',
        latestOutput: '72h Sri Lanka storm corridor & risk index active.',
        confidence: 0.96,
        status: AtlasAgentStatus.active,
      ),
      const AtlasAgentState(
        id: 11,
        name: 'Falcon Voice Dispatch Agent',
        role: 'Process EN/SI/TA hands-free distress speech',
        latestOutput: 'Multilingual voice wake-word & NLU standing by.',
        confidence: 0.94,
        status: AtlasAgentStatus.active,
      ),
      const AtlasAgentState(
        id: 12,
        name: 'LoRa Mesh Telemetry Agent',
        role: 'Relay off-grid ESP32 sensor & SOS packets',
        latestOutput: '3 SX1276 LoRa nodes linked via 433/868 MHz mesh.',
        confidence: 0.93,
        status: AtlasAgentStatus.active,
      ),
    ];

    final approvals = [
      AtlasApprovalDecision(
        id: 'apr_evac_01',
        agentName: 'Evacuation Agent',
        category: 'EVACUATION ROUTE',
        title: 'Activate North Ridge Safe Corridor',
        recommendation:
            'Reroute Ward 12 evacuees via Highground Ave toward Central College Shelter. Avoid submerged Riverbank Bridge.',
        impactSummary: 'Protects ~38 citizens • Requires human commander sign-off',
        createdAt: now.subtract(const Duration(minutes: 2)),
      ),
      AtlasApprovalDecision(
        id: 'apr_rescue_02',
        agentName: 'Rescue Coordination Agent',
        category: 'RESCUE PRIORITY',
        title: 'Dispatch Swift-Water Team to Ward 12',
        recommendation:
            'Prioritise Sector 12 Riverbank (LORA-ESP32-01 reports 132.4 cm water). Allocate Boat Unit B2 + 12 medical kits.',
        impactSummary: 'Urgency 9.1/10 • No auto-dispatch until approved',
        createdAt: now.subtract(const Duration(minutes: 4)),
      ),
      AtlasApprovalDecision(
        id: 'apr_comm_03',
        agentName: 'Communication Agent',
        category: 'PUBLIC ALERT',
        title: 'Broadcast LoRa & Push Evacuation Notice',
        recommendation:
            'Send geo-targeted evacuation alert to Ward 12 & Lowland Market Square devices and relay via LoRa gateway.',
        impactSummary: 'Reaches online + offline LoRa mesh nodes',
        createdAt: now.subtract(const Duration(minutes: 5)),
      ),
    ];

    return AtlasSystemSnapshot(
      agents: agents,
      loraNodes: nodes,
      approvals: approvals,
      resources: const AtlasResourceInventory(
        rescueTeamsAvailable: 6,
        rescueVehiclesReady: 9,
        medicalKits: 145,
        foodWaterPacks: 620,
        activeShelters: 4,
      ),
      situationSummary:
          'ATLAS Central Orchestrator: $activeCount active hazards correlated with 3 ESP32 LoRa nodes. '
          'Water level at Ward 12 Bridge (132.4 cm) exceeds critical threshold. '
          '3 critical recommendations await human commander approval.',
      lastOrchestratedAt: now,
    );
  }

  /// Runs a fresh 9-agent orchestration cycle using current hazards & LoRa data
  void runOrchestrationCycle() {
    final hazards = ref.read(hazardListProvider);
    final fresh = _createSnapshot(hazards);
    // Preserve prior human decisions if IDs match
    final existingDecisions = {
      for (final a in state.approvals) a.id: a.status,
    };
    final mergedApprovals = fresh.approvals
        .map((a) => a.copyWith(status: existingDecisions[a.id] ?? a.status))
        .toList();

    state = fresh.copyWith(
      approvals: mergedApprovals,
      loraNodes: state.loraNodes,
      lastOrchestratedAt: DateTime.now(),
    );
  }

  /// Simulates receiving an offline LoRa packet from an ESP32 sensor node
  void ingestSimulatedLoraPacket() {
    final now = DateTime.now();
    final updatedNodes = state.loraNodes.map((node) {
      if (node.nodeId == 'LORA-ESP32-01') {
        final nextWater = (node.waterLevelCm + 4.2).clamp(95.0, 185.0);
        return LoraSensorNode(
          nodeId: node.nodeId,
          hardware: node.hardware,
          sector: node.sector,
          waterLevelCm: double.parse(nextWater.toStringAsFixed(1)),
          temperatureC: node.temperatureC,
          humidityPct: 95.2,
          pressureHpa: 993.5,
          rssiDbm: -76,
          snrDb: 8.9,
          batteryPct: node.batteryPct,
          lastPacketAt: now,
        );
      }
      return node;
    }).toList();

    final primaryNode = updatedNodes.first;
    final updatedAgents = state.agents.map((agent) {
      if (agent.id == 1) {
        return agent.copyWith(
          latestOutput:
              'LoRa RX ${primaryNode.nodeId}: ${primaryNode.waterLevelCm} cm water (offline RF link OK).',
        );
      }
      return agent;
    }).toList();

    state = state.copyWith(
      loraNodes: updatedNodes,
      agents: updatedAgents,
      lastOrchestratedAt: now,
      situationSummary:
          'LoRa Gateway ingested offline RF packet from ${primaryNode.nodeId} '
          '(${primaryNode.waterLevelCm} cm water level, RSSI ${primaryNode.rssiDbm} dBm). '
          'All critical actions remain gated on human commander approval.',
    );
  }

  /// Human-in-the-loop approval or rejection of an AI recommendation
  void decideApproval(String decisionId, AtlasApprovalStatus decision) {
    final updatedApprovals = state.approvals.map((item) {
      if (item.id == decisionId) {
        return item.copyWith(status: decision);
      }
      return item;
    }).toList();

    final pending =
        updatedApprovals.where((a) => a.status == AtlasApprovalStatus.pending).length;

    state = state.copyWith(
      approvals: updatedApprovals,
      situationSummary:
          'Human Commander updated decision $decisionId to ${decision.name.toUpperCase()}. '
          '$pending recommendation(s) still awaiting human approval.',
    );
  }
}

final atlasOrchestratorProvider =
    NotifierProvider<AtlasOrchestratorNotifier, AtlasSystemSnapshot>(() {
  return AtlasOrchestratorNotifier();
});
