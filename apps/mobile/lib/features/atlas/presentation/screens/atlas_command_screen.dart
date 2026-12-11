import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../services/atlas_orchestrator_service.dart';

class AtlasCommandScreen extends ConsumerWidget {
  const AtlasCommandScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.dsColors;
    final snapshot = ref.watch(atlasOrchestratorProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text('Falcon 12-Agent Command', style: AppTypography.title(c.textPrimary)),
        actions: [
          Semantics(
            button: true,
            label: 'Run 12-Agent Orchestration Cycle',
            child: IconButton(
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTouchTarget,
                minHeight: AppSpacing.minTouchTarget,
              ),
              icon: Icon(Icons.refresh_rounded, color: c.textPrimary),
              tooltip: 'Run Orchestration Cycle',
              onPressed: () {
                HapticFeedback.lightImpact();
                ref.read(atlasOrchestratorProvider.notifier).runOrchestrationCycle();
              },
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          AppSpacing.md,
          AppSpacing.screenPadding,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Central AI Orchestrator Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: c.navy,
                borderRadius: BorderRadius.circular(AppRadii.hero),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      _StatusChip(
                        icon: Icons.hub_rounded,
                        label: 'FALCON AI ORCHESTRATOR',
                        color: c.info,
                      ),
                      _StatusChip(
                        icon: Icons.verified_user_rounded,
                        label: 'HUMAN APPROVAL REQUIRED',
                        color: c.warning,
                      ),
                      _StatusChip(
                        icon: Icons.auto_awesome_rounded,
                        label: '13 AI FEATURES (9+4)',
                        color: c.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    '12-Agent Disaster Coordination',
                    style: AppTypography.title(Colors.white),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    snapshot.situationSummary,
                    style: AppTypography.bodySmall(Colors.white.withValues(alpha: 0.85)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sectionGap),

            // 2. Human-in-the-Loop Approval Queue
            _SectionHeader(
              title: 'HUMAN APPROVAL QUEUE',
              badgeText: '${snapshot.pendingApprovalCount} Pending',
              badgeColor: snapshot.pendingApprovalCount > 0 ? c.warning : c.success,
              badgeTint: snapshot.pendingApprovalCount > 0 ? c.warningTint : c.successTint,
            ),
            const SizedBox(height: AppSpacing.md),
            ...snapshot.approvals.map((item) => _ApprovalCard(decision: item)),
            const SizedBox(height: AppSpacing.sectionGap),

            // 3. LoRa ESP32 Offline Sensor Network
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'LORA ESP32 SENSOR GATEWAY',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sectionLabel(c.textSecondary),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Simulate Offline LoRa Packet',
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppSpacing.minTouchTarget),
                    child: TextButton.icon(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        ref
                            .read(atlasOrchestratorProvider.notifier)
                            .ingestSimulatedLoraPacket();
                      },
                      icon: Icon(Icons.sensors_rounded, size: 18, color: c.routesColor),
                      label: Text(
                        'Simulate RF Packet',
                        style: AppTypography.tileLabel(c.routesColor),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ...snapshot.loraNodes.map((node) => _LoraNodeCard(node: node)),
            const SizedBox(height: AppSpacing.sectionGap),

            // 4. Resource Inventory Summary
            _SectionHeader(
              title: 'RESOURCE ALLOCATION INVENTORY',
              badgeText: '${snapshot.resources.activeShelters} Shelters',
              badgeColor: c.safetyColor,
              badgeTint: c.safetyTint,
            ),
            const SizedBox(height: AppSpacing.md),
            _ResourceSummaryCard(resources: snapshot.resources),
            const SizedBox(height: AppSpacing.sectionGap),

            // 5. All 12 Specialized Falcon Agents
            _SectionHeader(
              title: '12 SPECIALIZED FALCON AGENTS',
              badgeText: '12 Active',
              badgeColor: c.info,
              badgeTint: c.infoTint,
            ),
            const SizedBox(height: AppSpacing.md),
            ...snapshot.agents.map((agent) => _AgentStatusTile(agent: agent)),
            const SizedBox(height: AppSpacing.sectionGap),

            // 6. 4 Core Citizen & Backend AI Engines (13 AI Features Total)
            _SectionHeader(
              title: '4 CORE CITIZEN & BACKEND AI ENGINES',
              badgeText: '13 Total',
              badgeColor: c.success,
              badgeTint: c.successTint,
            ),
            const SizedBox(height: AppSpacing.md),
            const _CoreAiEngineTile(
              index: 10,
              name: 'Falcon Voice AI + Gemini Crisis NLU',
              role: 'Hands-free wake-word & distress speech-to-intent (Gemini 1.5 Flash + offline NLU)',
            ),
            const _CoreAiEngineTile(
              index: 11,
              name: 'Image & Location Verification AI',
              role: 'Photo & EXIF-to-GPS validation against reported coordinates',
            ),
            const _CoreAiEngineTile(
              index: 12,
              name: 'Weather Cross-Check & DBSCAN Clustering AI',
              role: 'Rainfall/river correlation & spatial-temporal incident clustering',
            ),
            const _CoreAiEngineTile(
              index: 13,
              name: 'Hazard Aggregator, Risk Scoring & Anti-Spam AI',
              role: 'Urgency scoring, spam filtering & automated 4-channel alert routing',
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadii.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AppSpacing.xs),
          Text(label, style: AppTypography.caption(Colors.white)),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String badgeText;
  final Color badgeColor;
  final Color badgeTint;

  const _SectionHeader({
    required this.title,
    required this.badgeText,
    required this.badgeColor,
    required this.badgeTint,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.sectionLabel(c.textSecondary),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
          decoration: BoxDecoration(
            color: badgeTint,
            borderRadius: BorderRadius.circular(AppRadii.chip),
          ),
          child: Text(badgeText, style: AppTypography.caption(badgeColor)),
        ),
      ],
    );
  }
}

class _ApprovalCard extends ConsumerWidget {
  final AtlasApprovalDecision decision;

  const _ApprovalCard({required this.decision});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.dsColors;
    final isPending = decision.status == AtlasApprovalStatus.pending;
    final isApproved = decision.status == AtlasApprovalStatus.approved;
    final statusColor = isPending
        ? c.warning
        : (isApproved ? c.success : c.danger);
    final statusTint = isPending
        ? c.warningTint
        : (isApproved ? c.successTint : c.dangerTint);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: isPending ? c.warning.withValues(alpha: 0.4) : c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${decision.agentName} • ${decision.category}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption(c.textSecondary),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                decoration: BoxDecoration(
                  color: statusTint,
                  borderRadius: BorderRadius.circular(AppRadii.chip),
                ),
                child: Text(
                  decision.status.name.toUpperCase(),
                  style: AppTypography.caption(statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(decision.title, style: AppTypography.cardTitle(c.textPrimary)),
          const SizedBox(height: AppSpacing.xs),
          Text(decision.recommendation, style: AppTypography.bodySmall(c.textSecondary)),
          const SizedBox(height: AppSpacing.sm),
          Text(decision.impactSummary, style: AppTypography.caption(c.info)),
          if (isPending) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    button: true,
                    label: 'Reject ${decision.title}',
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, AppSpacing.minTouchTarget),
                        foregroundColor: c.danger,
                      ),
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        ref
                            .read(atlasOrchestratorProvider.notifier)
                            .decideApproval(decision.id, AtlasApprovalStatus.rejected);
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('Reject'),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: 'Approve ${decision.title}',
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, AppSpacing.minTouchTarget),
                        backgroundColor: c.success,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        ref
                            .read(atlasOrchestratorProvider.notifier)
                            .decideApproval(decision.id, AtlasApprovalStatus.approved);
                      },
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Approve'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _LoraNodeCard extends StatelessWidget {
  final LoraSensorNode node;

  const _LoraNodeCard({required this.node});

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;
    final alert = node.isFloodThresholdExceeded;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: alert ? c.danger.withValues(alpha: 0.4) : c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: alert ? c.dangerTint : c.routesTint,
                  borderRadius: BorderRadius.circular(AppRadii.iconBox),
                ),
                child: Icon(
                  Icons.router_rounded,
                  size: 20,
                  color: alert ? c.danger : c.routesColor,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${node.nodeId} • ${node.sector}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.cardTitle(c.textPrimary),
                    ),
                    Text(
                      '${node.hardware} • RSSI ${node.rssiDbm} dBm • SNR ${node.snrDb} dB',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption(c.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _NodeMetric('Water', '${node.waterLevelCm} cm',
                    alert ? c.danger : c.info, c.textSecondary),
              ),
              Expanded(
                child: _NodeMetric(
                    'Temp', '${node.temperatureC}°C', c.warning, c.textSecondary),
              ),
              Expanded(
                child: _NodeMetric(
                    'Humidity', '${node.humidityPct}%', c.weatherColor, c.textSecondary),
              ),
              Expanded(
                child: _NodeMetric(
                    'Pressure', '${node.pressureHpa}', c.reportColor, c.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NodeMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Color labelColor;

  const _NodeMetric(this.label, this.value, this.valueColor, this.labelColor);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.tileLabel(valueColor),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.caption(labelColor),
        ),
      ],
    );
  }
}

class _ResourceSummaryCard extends StatelessWidget {
  final AtlasResourceInventory resources;

  const _ResourceSummaryCard({required this.resources});

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _NodeMetric(
              'Teams',
              '${resources.rescueTeamsAvailable}',
              c.info,
              c.textSecondary,
            ),
          ),
          Expanded(
            child: _NodeMetric(
              'Vehicles',
              '${resources.rescueVehiclesReady}',
              c.warning,
              c.textSecondary,
            ),
          ),
          Expanded(
            child: _NodeMetric(
              'Medical',
              '${resources.medicalKits}',
              c.danger,
              c.textSecondary,
            ),
          ),
          Expanded(
            child: _NodeMetric(
              'Food/Water',
              '${resources.foodWaterPacks}',
              c.success,
              c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AgentStatusTile extends StatelessWidget {
  final AtlasAgentState agent;

  const _AgentStatusTile({required this.agent});

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;
    final awaiting = agent.status == AtlasAgentStatus.awaitingApproval;
    final color = awaiting ? c.warning : c.success;
    final tint = awaiting ? c.warningTint : c.successTint;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.tile),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(AppRadii.iconBox),
            ),
            child: Center(
              child: Text(
                '${agent.id}',
                style: AppTypography.cardTitle(color),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  agent.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle(c.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  agent.latestOutput,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall(c.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '${(agent.confidence * 100).toInt()}%',
            style: AppTypography.tileLabel(color),
          ),
        ],
      ),
    );
  }
}

class _CoreAiEngineTile extends StatelessWidget {
  final int index;
  final String name;
  final String role;

  const _CoreAiEngineTile({
    required this.index,
    required this.name,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.dsColors;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.tile),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.successTint,
              borderRadius: BorderRadius.circular(AppRadii.iconBox),
            ),
            child: Center(
              child: Text(
                '$index',
                style: AppTypography.cardTitle(c.success),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.cardTitle(c.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  role,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall(c.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Icon(Icons.check_circle_rounded, size: 18, color: c.success),
        ],
      ),
    );
  }
}
