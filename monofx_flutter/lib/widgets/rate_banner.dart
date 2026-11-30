/// Rate status banner — ported from `SyncBanner` in `src/App.tsx`.
library;

import 'package:flutter/material.dart';

import '../core/money.dart';
import '../data/rates_repository.dart';
import '../theme/mono_colors.dart';

class RateBanner extends StatelessWidget {
  const RateBanner({super.key, required this.state, this.onRefresh});

  final RatesSnapshot state;
  final VoidCallback? onRefresh;

  static const _mono = TextStyle(
    fontFamily: 'Courier New',
    fontSize: 9,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.4,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.mono;
    final text = _bannerText(state);
    final dot = switch (state.status) {
      RateStatus.live => c.invert,
      RateStatus.boot => c.faint,
      _ => Colors.transparent,
    };
    final offset = DateTime.now().timeZoneOffset.inHours;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: c.panel,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.line),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: dot,
              shape: BoxShape.circle,
              border: dot == Colors.transparent ? Border.all(color: c.muted) : null,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _mono.copyWith(color: c.muted),
            ),
          ),
          Text(
            'UTC${offset >= 0 ? '+' : ''}$offset',
            style: _mono.copyWith(color: c.faint),
          ),
          if (onRefresh != null) ...[
            const SizedBox(width: 8),
            InkWell(
              onTap: onRefresh,
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  Icons.refresh,
                  size: 14,
                  color: state.refreshing ? c.muted : c.faint,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _bannerText(RatesSnapshot s) {
    final time = s.lastUpdated;
    switch (s.status) {
      case RateStatus.live:
        return time != null ? 'LIVE RATES · SYNCED ${fmtClock(time)}' : 'LIVE RATES';
      case RateStatus.cached:
        return time != null
            ? 'SERVER UNREACHABLE · CACHED ${fmtClock(time)}'
            : 'CACHED RATES';
      case RateStatus.offline:
        return time != null ? 'OFFLINE · LAST UPDATED ${fmtClock(time)}' : 'OFFLINE';
      case RateStatus.fallback:
        return 'REFERENCE RATES · NOT LIVE DATA';
      case RateStatus.boot:
        return 'CONTACTING RATE SERVER…';
    }
  }
}
