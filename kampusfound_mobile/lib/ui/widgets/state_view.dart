import 'package:flutter/material.dart';
import '../../state/ui_state.dart';

/// Reusable generic view widget mapping sealed [UiState] to UI (SWSL P12 Slide 22).
class StateView<T> extends StatelessWidget {
  final UiState<T> state;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;
  final String? emptyText;

  const StateView({
    super.key,
    required this.state,
    required this.builder,
    required this.onRetry,
    this.emptyText,
  });

  String _formatClock(DateTime dt) {
    final local = dt.toLocal();
    return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return switch (state) {
      UiIdle() => const SizedBox.shrink(),
      UiLoading(previous: null, message: final msg) => Center(
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                if (msg != null) ...[
                  const SizedBox(height: 12),
                  Text(msg, style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B))),
                ],
              ],
            ),
          ),
        ),
      UiLoading(previous: final prev?) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LinearProgressIndicator(minHeight: 3),
            builder(prev),
          ],
        ),
      UiFailure(message: final msg, previous: null) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.cloud_off_rounded, size: 42, color: Color(0xFFDC2626)),
                const SizedBox(height: 10),
                Text(
                  msg,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13.5, color: Color(0xFF334155)),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Coba Lagi'),
                ),
              ],
            ),
          ),
        ),
      UiFailure(message: final msg, previous: final prev?) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, size: 18, color: Color(0xFFDC2626)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(msg, style: const TextStyle(fontSize: 12, color: Color(0xFF991B1B))),
                  ),
                  TextButton(onPressed: onRetry, child: const Text('Muat Ulang')),
                ],
              ),
            ),
            builder(prev),
          ],
        ),
      UiSuccess(data: final data, fromCache: final cached, savedAt: final at, notice: final notice) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (cached && (notice != null || at != null))
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.wifi_off_rounded, size: 18, color: Color(0xFFB45309)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        at != null
                            ? 'Offline — data tersimpan pukul ${_formatClock(at)}'
                            : (notice ?? 'Menampilkan data cache lokal'),
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF92400E)),
                      ),
                    ),
                    TextButton(onPressed: onRetry, child: const Text('Segarkan')),
                  ],
                ),
              ),
            if (data is List && data.isEmpty && emptyText != null)
              Padding(
                padding: const EdgeInsets.all(36),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.inbox_outlined, size: 44, color: Color(0xFF94A3B8)),
                      const SizedBox(height: 10),
                      Text(
                        emptyText!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13.5, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
              )
            else
              builder(data),
          ],
        ),
    };
  }
}
