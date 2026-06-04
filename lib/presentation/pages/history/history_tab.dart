import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/utils/temperature_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/temperature_record_entity.dart';
import '../../blocs/auth/auth_cubit.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/history/history_cubit.dart';
import '../../widgets/common/tw_card.dart';
import '../../widgets/common/tw_status_badge.dart';

class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab>
    with SingleTickerProviderStateMixin {
  final _searchCtrl = TextEditingController();
  String _selectedPeriod = AppConstants.chartDaily;
  String _selectedFilter = 'all';
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadHistory();
  }

  void _loadHistory() {
    final authState = context.read<AuthCubit>().state;
    if (authState is AuthAuthenticated) {
      context.read<HistoryCubit>().loadHistory(
            authState.user.uid,
            period: _selectedPeriod,
          );
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _tabController.dispose();
    super.dispose();
  }

  List<TemperatureRecordEntity> _applyFilter(
      List<TemperatureRecordEntity> records) {
    List<TemperatureRecordEntity> filtered = records;
    if (_searchCtrl.text.isNotEmpty) {
      filtered = filtered
          .where((r) =>
              r.status.toLowerCase().contains(_searchCtrl.text.toLowerCase()) ||
              r.temperature.toString().contains(_searchCtrl.text))
          .toList();
    }
    if (_selectedFilter != 'all') {
      filtered = filtered.where((r) => r.status == _selectedFilter).toList();
    }
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.loc;
    return BlocListener<AuthCubit, AuthState>(
      listenWhen: (previous, current) {
        final previousUid =
            previous is AuthAuthenticated ? previous.user.uid : null;
        final currentUid =
            current is AuthAuthenticated ? current.user.uid : null;
        return currentUid != null && currentUid != previousUid;
      },
      listener: (_, __) => _loadHistory(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.t('temperature_history')),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadHistory,
              tooltip: 'Refresh',
            ),
          ],
          bottom: TabBar(
            controller: _tabController,
            tabs: [
              Tab(
                  icon: const Icon(Icons.show_chart, size: 18),
                  text: l.t('trend_title')),
              Tab(
                  icon: const Icon(Icons.list_alt, size: 18),
                  text: l.t('analytics_title')),
            ],
          ),
        ),
        body: BlocBuilder<HistoryCubit, HistoryState>(
          builder: (context, state) {
            if (state is HistoryLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state is HistoryError) {
              return _buildError(context, state.message);
            }
            if (state is HistoryLoaded) {
              return TabBarView(
                controller: _tabController,
                children: [
                  _buildTrendTab(context, state),
                  _buildAnalyticsTab(context, state),
                ],
              );
            }
            return const Center(child: CircularProgressIndicator());
          },
        ),
      ),
    );
  }

  // ── Error State ──────────────────────────────────────────────
  Widget _buildError(BuildContext context, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline,
              size: 48, color: AppColors.alertRed.withValues(alpha: 0.6)),
          const SizedBox(height: 12),
          Text(message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _loadHistory,
            icon: const Icon(Icons.refresh, size: 16),
            label: Text(context.tr('error_generic')),
          ),
        ],
      ),
    );
  }

  // ── Period Selector ──────────────────────────────────────────
  Widget _buildPeriodSelector(BuildContext context) {
    final l = context.loc;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _periodChip(l.t('period_daily'), AppConstants.chartDaily),
          const SizedBox(width: 8),
          _periodChip(l.t('period_weekly'), AppConstants.chartWeekly),
          const SizedBox(width: 8),
          _periodChip(l.t('period_monthly'), AppConstants.chartMonthly),
        ],
      ),
    );
  }

  Widget _periodChip(String label, String value) {
    final isSelected = _selectedPeriod == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _selectedPeriod = value);
          _loadHistory();
        }
      },
      selectedColor: AppColors.medicalBlue,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.white : null,
        fontWeight: FontWeight.w600,
        fontFamily: 'Inter',
        fontSize: 13,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }

  // ── TREND TAB ────────────────────────────────────────────────
  Widget _buildTrendTab(BuildContext context, HistoryLoaded state) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _buildPeriodSelector(context),
        const SizedBox(height: 16),
        if (state.stats != null) _buildStatsRow(context, state.stats!),
        const SizedBox(height: 16),
        _buildLineChart(context, state),
        const SizedBox(height: 16),
        _buildTrendAnalysisCard(context, state),
        const SizedBox(height: 16),
        _buildSearchAndFilter(context, state),
        const SizedBox(height: 12),
        ..._buildRecordsList(context, state),
      ],
    );
  }

  // ── Stats Row ─────────────────────────────────────────────────
  Widget _buildStatsRow(BuildContext context, Map<String, dynamic> stats) {
    final l = context.loc;
    final count = stats['count'] as int? ?? 0;
    if (count == 0) return const SizedBox.shrink();
    return Row(
      children: [
        Expanded(
            child: _statCard(
                context,
                l.t('stat_avg'),
                '${(stats['avg'] as double).toStringAsFixed(1)}°',
                AppColors.medicalBlue)),
        const SizedBox(width: 8),
        Expanded(
            child: _statCard(
                context,
                l.t('stat_min'),
                '${(stats['min'] as double).toStringAsFixed(1)}°',
                AppColors.hypothermiaColor)),
        const SizedBox(width: 8),
        Expanded(
            child: _statCard(
                context,
                l.t('stat_max'),
                '${(stats['max'] as double).toStringAsFixed(1)}°',
                AppColors.feverColor)),
        const SizedBox(width: 8),
        Expanded(
            child: _statCard(
                context, l.t('stat_total'), '$count', AppColors.healthGreen)),
      ],
    );
  }

  Widget _statCard(
      BuildContext context, String label, String value, Color color) {
    return TwCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: color,
              )),
          const SizedBox(height: 3),
          Text(label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.5),
                  ),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  // ── Line Chart ────────────────────────────────────────────────
  Widget _buildLineChart(BuildContext context, HistoryLoaded state) {
    final l = context.loc;
    if (state.records.isEmpty) {
      return TwCard(
        child: SizedBox(
          height: 200,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.show_chart,
                    size: 48,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.15)),
                const SizedBox(height: 8),
                Text(l.t('no_data_period'),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.4),
                        )),
              ],
            ),
          ),
        ),
      );
    }

    // Build spots — reversed so oldest is leftmost
    final reversed = state.records.reversed.toList();
    final spots = reversed.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value.temperature);
    }).toList();

    // X-axis label dates
    final labelCount = reversed.length > 6 ? 6 : reversed.length;
    final step = (reversed.length / labelCount).ceil();

    return TwCard(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Row(
              children: [
                Text(l.t('trend_title'),
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const Spacer(),
                _legendDot(AppColors.hypothermiaColor, l.t('stat_hypothermia')),
                const SizedBox(width: 10),
                _legendDot(AppColors.normalColor, l.t('stat_normal')),
                const SizedBox(width: 10),
                _legendDot(AppColors.feverColor, l.t('stat_fever')),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                clipData: const FlClipData.all(),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: true,
                  horizontalInterval: 1,
                  verticalInterval: step.toDouble(),
                  getDrawingHorizontalLine: (_) => FlLine(
                    color:
                        Theme.of(context).dividerColor.withValues(alpha: 0.4),
                    strokeWidth: 1,
                  ),
                  getDrawingVerticalLine: (_) => FlLine(
                    color:
                        Theme.of(context).dividerColor.withValues(alpha: 0.2),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 38,
                      interval: 1,
                      getTitlesWidget: (value, _) => Padding(
                        padding: const EdgeInsets.only(right: 4),
                        child: Text('${value.toInt()}°',
                            style: const TextStyle(
                                fontSize: 10, fontFamily: 'Inter')),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: step.toDouble(),
                      getTitlesWidget: (value, _) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= reversed.length) {
                          return const SizedBox.shrink();
                        }
                        final dt = reversed[idx].timestamp;
                        final label = _selectedPeriod == AppConstants.chartDaily
                            ? DateFormat('HH:mm').format(dt)
                            : DateFormat('dd/MM').format(dt);
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(label,
                              style: const TextStyle(
                                  fontSize: 9, fontFamily: 'Inter')),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minY: 33,
                maxY: 41,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    curveSmoothness: 0.3,
                    gradient: const LinearGradient(colors: [
                      AppColors.hypothermiaColor,
                      AppColors.normalColor,
                      AppColors.feverColor,
                    ]),
                    barWidth: 2.5,
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.medicalBlue.withValues(alpha: 0.2),
                          AppColors.medicalBlue.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                    dotData: FlDotData(
                      show: spots.length <= 30,
                      getDotPainter: (spot, _, __, idx) {
                        final rec = reversed[idx];
                        final st = TemperatureUtils.parseStatus(rec.status);
                        return FlDotCirclePainter(
                          radius: 3.5,
                          color: TemperatureUtils.statusColor(st),
                          strokeWidth: 1.5,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
                  ),
                ],
                extraLinesData: ExtraLinesData(horizontalLines: [
                  HorizontalLine(
                      y: 35.0,
                      color: AppColors.hypothermiaColor.withValues(alpha: 0.5),
                      strokeWidth: 1.2,
                      dashArray: [5, 4],
                      label: HorizontalLineLabel(
                          show: true,
                          alignment: Alignment.topLeft,
                          labelResolver: (_) => '35°',
                          style: const TextStyle(
                              fontSize: 9,
                              color: AppColors.hypothermiaColor,
                              fontFamily: 'Inter'))),
                  HorizontalLine(
                      y: 37.5,
                      color: AppColors.feverColor.withValues(alpha: 0.5),
                      strokeWidth: 1.2,
                      dashArray: [5, 4],
                      label: HorizontalLineLabel(
                          show: true,
                          alignment: Alignment.topLeft,
                          labelResolver: (_) => '37.5°',
                          style: const TextStyle(
                              fontSize: 9,
                              color: AppColors.feverColor,
                              fontFamily: 'Inter'))),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label,
            style: const TextStyle(
                fontSize: 10,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w500)),
      ],
    );
  }

  // ── Trend Analysis Card ───────────────────────────────────────
  Widget _buildTrendAnalysisCard(BuildContext context, HistoryLoaded state) {
    final l = context.loc;
    if (state.records.length < 2) return const SizedBox.shrink();

    final records = state.records;
    final latest = records.first.temperature;
    final previous = records.length > 1 ? records[1].temperature : latest;
    final diff = latest - previous;

    String trendKey;
    IconData trendIcon;
    Color trendColor;
    if (diff.abs() < 0.2) {
      trendKey = 'trend_stable';
      trendIcon = Icons.trending_flat_rounded;
      trendColor = AppColors.healthGreen;
    } else if (diff > 0) {
      trendKey = 'trend_rising';
      trendIcon = Icons.trending_up_rounded;
      trendColor = AppColors.feverColor;
    } else {
      trendKey = 'trend_falling';
      trendIcon = Icons.trending_down_rounded;
      trendColor = AppColors.hypothermiaColor;
    }

    final stats = state.stats;
    final feverCount = stats?['feverCount'] as int? ?? 0;
    final highest = stats?['max'] as double? ?? 0.0;
    final lowest = stats?['min'] as double? ?? 0.0;
    final total = stats?['count'] as int? ?? 0;

    return TwCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights_rounded,
                  color: AppColors.medicalBlue, size: 20),
              const SizedBox(width: 8),
              Text(l.t('trend_analysis'),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 16),
          // Trend indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: trendColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: trendColor.withValues(alpha: 0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(trendIcon, color: trendColor, size: 22),
                const SizedBox(width: 8),
                Text(l.t(trendKey),
                    style: TextStyle(
                      color: trendColor,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Inter',
                      fontSize: 14,
                    )),
                if (diff.abs() >= 0.2) ...[
                  const SizedBox(width: 6),
                  Text(
                    '${diff > 0 ? '+' : ''}${diff.toStringAsFixed(1)}°C',
                    style: TextStyle(
                      color: trendColor.withValues(alpha: 0.8),
                      fontSize: 12,
                      fontFamily: 'Inter',
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Stats grid
          Row(
            children: [
              _analyticChip(context, l.t('highest_today'),
                  '${highest.toStringAsFixed(1)}°C', AppColors.feverColor),
              const SizedBox(width: 8),
              _analyticChip(context, l.t('lowest_today'),
                  '${lowest.toStringAsFixed(1)}°C', AppColors.hypothermiaColor),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _analyticChip(context, l.t('readings_today'), '$total',
                  AppColors.medicalBlue),
              const SizedBox(width: 8),
              _analyticChip(context, l.t('fever_episodes'), '$feverCount',
                  AppColors.alertRed),
            ],
          ),
        ],
      ),
    );
  }

  Widget _analyticChip(
      BuildContext context, String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: color,
                )),
            const SizedBox(height: 2),
            Text(label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.55),
                    )),
          ],
        ),
      ),
    );
  }

  // ── Search + Filter ───────────────────────────────────────────
  Widget _buildSearchAndFilter(BuildContext context, HistoryLoaded state) {
    final l = context.loc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchCtrl,
          decoration: InputDecoration(
            hintText: l.t('search_hint'),
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            suffixIcon: _searchCtrl.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() {});
                    },
                  )
                : null,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _filterChip(l.t('filter_all'), 'all'),
              const SizedBox(width: 6),
              _filterChip(l.t('filter_normal'), 'normal'),
              const SizedBox(width: 6),
              _filterChip(l.t('filter_fever'), 'fever'),
              const SizedBox(width: 6),
              _filterChip(l.t('filter_hypothermia'), 'hypothermia'),
            ],
          ),
        ),
      ],
    );
  }

  Widget _filterChip(String label, String value) {
    final isSelected = _selectedFilter == value;
    Color chipColor;
    switch (value) {
      case 'fever':
        chipColor = AppColors.feverColor;
        break;
      case 'hypothermia':
        chipColor = AppColors.hypothermiaColor;
        break;
      case 'normal':
        chipColor = AppColors.normalColor;
        break;
      default:
        chipColor = AppColors.medicalBlue;
    }
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedFilter = value),
      selectedColor: chipColor.withValues(alpha: 0.2),
      checkmarkColor: chipColor,
      side: BorderSide(
          color: isSelected
              ? chipColor.withValues(alpha: 0.6)
              : Colors.transparent),
      labelStyle: TextStyle(
        fontSize: 12,
        fontFamily: 'Inter',
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
        color: isSelected ? chipColor : null,
      ),
    );
  }

  // ── Records List ──────────────────────────────────────────────
  List<Widget> _buildRecordsList(BuildContext context, HistoryLoaded state) {
    final l = context.loc;
    final records = _applyFilter(state.records);

    if (records.isEmpty) {
      return [
        const SizedBox(height: 32),
        Center(
          child: Column(
            children: [
              Icon(Icons.history_rounded,
                  size: 56,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.15)),
              const SizedBox(height: 12),
              Text(l.t('no_records_found'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.4),
                      )),
            ],
          ),
        ),
      ];
    }

    final countText = records.length == 1
        ? l.tCount('records_count', records.length)
        : l.tCount('records_count_plural', records.length);

    return [
      const SizedBox(height: 4),
      Text(countText,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
              )),
      const SizedBox(height: 8),
      ...records.map((record) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _buildRecordTile(context, record),
          )),
    ];
  }

  Widget _buildRecordTile(
      BuildContext context, TemperatureRecordEntity record) {
    final status = TemperatureUtils.parseStatus(record.status);
    final color = TemperatureUtils.statusColor(status);

    return TwCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showRecordDetail(context, record),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              // Color bar
              Container(
                width: 4,
                height: 52,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 14),
              // Temperature icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(TemperatureUtils.statusIcon(status),
                    color: color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      TemperatureUtils.formatTemperature(record.temperature),
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700, color: color),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppDateUtils.formatDateTime(record.timestamp),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.5),
                          ),
                    ),
                  ],
                ),
              ),
              TwStatusBadge(status: status),
              const SizedBox(width: 4),
              IconButton(
                icon: Icon(Icons.delete_outline_rounded,
                    size: 20, color: AppColors.alertRed.withValues(alpha: 0.6)),
                onPressed: () => _confirmDelete(context, record),
                tooltip: context.tr('delete'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Record Detail Bottom Sheet ────────────────────────────────
  void _showRecordDetail(BuildContext context, TemperatureRecordEntity record) {
    final l = context.loc;
    final status = TemperatureUtils.parseStatus(record.status);
    final color = TemperatureUtils.statusColor(status);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(TemperatureUtils.statusIcon(status),
                  color: color, size: 40),
            ),
            const SizedBox(height: 16),
            Text(TemperatureUtils.formatTemperature(record.temperature),
                style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 48,
                    fontWeight: FontWeight.w700,
                    color: color)),
            const SizedBox(height: 8),
            TwStatusBadge(status: status, large: true),
            const SizedBox(height: 20),
            _detailRow(context, Icons.access_time_outlined,
                AppDateUtils.formatDateTime(record.timestamp)),
            if (record.deviceId != null)
              _detailRow(context, Icons.bluetooth, record.deviceId!),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.alertRed, size: 18),
                label: Text(l.t('delete'),
                    style: const TextStyle(color: AppColors.alertRed)),
                onPressed: () {
                  Navigator.pop(ctx);
                  _confirmDelete(context, record);
                },
                style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.alertRed),
                    padding: const EdgeInsets.symmetric(vertical: 12)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(BuildContext context, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon,
              size: 18,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.4)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    )),
          ),
        ],
      ),
    );
  }

  // ── Delete Confirm ────────────────────────────────────────────
  Future<void> _confirmDelete(
      BuildContext context, TemperatureRecordEntity record) async {
    final authCubit = context.read<AuthCubit>();
    final historyCubit = context.read<HistoryCubit>();
    final l = context.loc;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.t('delete_record')),
        content: Text(l.t('delete_record_confirm')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.t('cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.t('delete'),
                style: const TextStyle(color: AppColors.alertRed)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final authState = authCubit.state;
      if (authState is AuthAuthenticated) {
        historyCubit.deleteRecord(authState.user.uid, record.id);
      }
    }
  }

  // ── ANALYTICS TAB ─────────────────────────────────────────────
  Widget _buildAnalyticsTab(BuildContext context, HistoryLoaded state) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _buildPeriodSelector(context),
        const SizedBox(height: 16),
        _buildDistributionCard(context, state),
        const SizedBox(height: 16),
        _buildBarChartCard(context, state),
        const SizedBox(height: 16),
        _buildStatusCountCards(context, state),
      ],
    );
  }

  // ── Pie/Distribution Card ─────────────────────────────────────
  Widget _buildDistributionCard(BuildContext context, HistoryLoaded state) {
    final l = context.loc;
    final stats = state.stats;
    if (stats == null || (stats['count'] as int? ?? 0) == 0) {
      return const SizedBox.shrink();
    }

    final total = (stats['count'] as int).toDouble();
    final feverCount = (stats['feverCount'] as int? ?? 0).toDouble();
    final normalCount = (stats['normalCount'] as int? ?? 0).toDouble();
    final hypoCount = (stats['hypothermiaCount'] as int? ?? 0).toDouble();

    final sections = <PieChartSectionData>[];
    if (feverCount > 0) {
      sections.add(PieChartSectionData(
        value: feverCount,
        color: AppColors.feverColor,
        title: '${(feverCount / total * 100).round()}%',
        radius: 60,
        titleStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            fontFamily: 'Inter'),
      ));
    }
    if (normalCount > 0) {
      sections.add(PieChartSectionData(
        value: normalCount,
        color: AppColors.normalColor,
        title: '${(normalCount / total * 100).round()}%',
        radius: 60,
        titleStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            fontFamily: 'Inter'),
      ));
    }
    if (hypoCount > 0) {
      sections.add(PieChartSectionData(
        value: hypoCount,
        color: AppColors.hypothermiaColor,
        title: '${(hypoCount / total * 100).round()}%',
        radius: 60,
        titleStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            fontFamily: 'Inter'),
      ));
    }

    return TwCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.donut_large_rounded,
                color: AppColors.medicalBlue, size: 20),
            const SizedBox(width: 8),
            Text(l.t('distribution_title'),
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 20),
          Row(
            children: [
              SizedBox(
                width: 140,
                height: 140,
                child: PieChart(PieChartData(
                  sections: sections,
                  centerSpaceRadius: 36,
                  sectionsSpace: 3,
                )),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (feverCount > 0)
                      _pieLegendRow(context, AppColors.feverColor,
                          l.t('filter_fever'), feverCount.toInt()),
                    const SizedBox(height: 8),
                    if (normalCount > 0)
                      _pieLegendRow(context, AppColors.normalColor,
                          l.t('filter_normal'), normalCount.toInt()),
                    const SizedBox(height: 8),
                    if (hypoCount > 0)
                      _pieLegendRow(context, AppColors.hypothermiaColor,
                          l.t('filter_hypothermia'), hypoCount.toInt()),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pieLegendRow(
      BuildContext context, Color color, String label, int count) {
    return Row(
      children: [
        Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 8),
        Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
        Text('$count',
            style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color)),
      ],
    );
  }

  // ── Bar Chart ─────────────────────────────────────────────────
  Widget _buildBarChartCard(BuildContext context, HistoryLoaded state) {
    final l = context.loc;
    if (state.records.length < 2) return const SizedBox.shrink();

    // Group by hour (daily) or by day (weekly/monthly)
    final Map<String, List<double>> grouped = {};
    for (final r in state.records.reversed) {
      final key = _selectedPeriod == AppConstants.chartDaily
          ? DateFormat('HH').format(r.timestamp)
          : DateFormat('dd/MM').format(r.timestamp);
      grouped.putIfAbsent(key, () => []).add(r.temperature);
    }

    final keys = grouped.keys.toList();
    final maxBars = 8;
    final displayKeys =
        keys.length > maxBars ? keys.sublist(keys.length - maxBars) : keys;

    final barGroups = displayKeys.asMap().entries.map((e) {
      final temps = grouped[e.value]!;
      final avg = temps.reduce((a, b) => a + b) / temps.length;
      final status = TemperatureUtils.parseStatus(avg < 35.0
          ? 'hypothermia'
          : avg > 37.5
              ? 'fever'
              : 'normal');
      final color = TemperatureUtils.statusColor(status);
      return BarChartGroupData(
        x: e.key,
        barRods: [
          BarChartRodData(
            toY: avg,
            fromY: 33,
            color: color,
            width: 20,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY: 41,
              fromY: 33,
              color: Theme.of(context).dividerColor.withValues(alpha: 0.15),
            ),
          )
        ],
      );
    }).toList();

    return TwCard(
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Row(children: [
              const Icon(Icons.bar_chart_rounded,
                  color: AppColors.medicalBlue, size: 20),
              const SizedBox(width: 8),
              Text(
                  _selectedPeriod == AppConstants.chartDaily
                      ? l.t('period_daily')
                      : _selectedPeriod == AppConstants.chartWeekly
                          ? l.t('period_weekly')
                          : l.t('period_monthly'),
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: 41,
                minY: 33,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => Theme.of(context).cardColor,
                    getTooltipItem: (group, _, rod, __) {
                      return BarTooltipItem(
                        '${rod.toY.toStringAsFixed(1)}°C',
                        TextStyle(
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w700,
                            color: rod.color),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 36,
                      interval: 2,
                      getTitlesWidget: (v, _) => Text('${v.toInt()}°',
                          style: const TextStyle(
                              fontSize: 10, fontFamily: 'Inter')),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (v, _) {
                        final idx = v.toInt();
                        if (idx < 0 || idx >= displayKeys.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(displayKeys[idx],
                              style: const TextStyle(
                                  fontSize: 9, fontFamily: 'Inter')),
                        );
                      },
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color:
                        Theme.of(context).dividerColor.withValues(alpha: 0.3),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: barGroups,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Status Count Cards ────────────────────────────────────────
  Widget _buildStatusCountCards(BuildContext context, HistoryLoaded state) {
    final l = context.loc;
    final stats = state.stats;
    if (stats == null || (stats['count'] as int? ?? 0) == 0) {
      return const SizedBox.shrink();
    }
    final feverCount = stats['feverCount'] as int? ?? 0;
    final normalCount = stats['normalCount'] as int? ?? 0;
    final hypoCount = stats['hypothermiaCount'] as int? ?? 0;

    return Row(
      children: [
        Expanded(
            child: _bigStatusCard(context, l.t('filter_normal'), normalCount,
                AppColors.normalColor, Icons.check_circle_outline_rounded)),
        const SizedBox(width: 8),
        Expanded(
            child: _bigStatusCard(context, l.t('filter_fever'), feverCount,
                AppColors.feverColor, Icons.local_fire_department_rounded)),
        const SizedBox(width: 8),
        Expanded(
            child: _bigStatusCard(context, l.t('filter_hypothermia'), hypoCount,
                AppColors.hypothermiaColor, Icons.ac_unit_rounded)),
      ],
    );
  }

  Widget _bigStatusCard(BuildContext context, String label, int count,
      Color color, IconData icon) {
    return TwCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 10),
          Text('$count',
              style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: color)),
          const SizedBox(height: 4),
          Text(label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.5),
                  ),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
