import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/auth_provider.dart';
import '../providers/layout_provider.dart';
import '../providers/locale_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';

class AccountsDocsScreen extends StatefulWidget {
  const AccountsDocsScreen({super.key});

  @override
  State<AccountsDocsScreen> createState() => _AccountsDocsScreenState();
}

class _AccountsDocsScreenState extends State<AccountsDocsScreen> {
  String _filter = 'all';

  Future<void> _openUrl(String rawUrl) async {
    final full = ApiService.resolveImageUrl(rawUrl);
    if (full.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Document summary available; file attachment pending from committee.')),
      );
      return;
    }
    final uri = Uri.tryParse(full);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = context.watch<LayoutProvider>();
    final loc = context.watch<LocaleProvider>();
    final summary = layout.ledgerSummary;

    final entries = layout.ledger.where((e) {
      if (_filter == 'income') return e.isIncome;
      if (_filter == 'expense') return !e.isIncome;
      return true;
    }).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.surfaceBg,
        appBar: AppBar(
          title: Text(loc.t('accounts_docs')),
          bottom: TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: loc.t('accounts')),
              Tab(text: loc.t('documents')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: Monthly Income & Expense Ledger
            RefreshIndicator(
              onRefresh: () => layout.refresh(token: context.read<AuthProvider>().token),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _SummaryTile(
                          label: loc.t('total_income'),
                          value: '₹${summary.totalIncome}',
                          color: AppColors.paidText,
                          bg: AppColors.paidBg,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _SummaryTile(
                          label: loc.t('total_expense'),
                          value: '₹${summary.totalExpense}',
                          color: AppColors.dueText,
                          bg: AppColors.dueBg,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppColors.forest,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          loc.t('net_balance'),
                          style: AppTypography.uiText(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70,
                          ),
                        ),
                        Text(
                          '₹${summary.netBalance}',
                          style: AppTypography.uiText(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Filter chips
                  Row(
                    children: [
                      _FilterPill(
                        label: 'All',
                        selected: _filter == 'all',
                        onTap: () => setState(() => _filter = 'all'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'Income',
                        selected: _filter == 'income',
                        onTap: () => setState(() => _filter = 'income'),
                      ),
                      const SizedBox(width: 8),
                      _FilterPill(
                        label: 'Expenses',
                        selected: _filter == 'expense',
                        onTap: () => setState(() => _filter = 'expense'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  if (entries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 32),
                      child: Center(
                        child: Text(
                          'No ledger entries found.',
                          style: AppTypography.uiText(color: AppColors.muted),
                        ),
                      ),
                    )
                  else
                    for (final item in entries)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: AppDecorations.softCard(radius: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: item.isIncome ? AppColors.paidBg : AppColors.dueBg,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                item.isIncome
                                    ? Icons.south_west_rounded
                                    : Icons.north_east_rounded,
                                size: 20,
                                color: item.isIncome ? AppColors.paidText : AppColors.dueText,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: AppTypography.uiText(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${item.category} · ${item.date}',
                                    style: AppTypography.uiText(
                                      fontSize: 12,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                  if (item.notes.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      item.notes,
                                      style: AppTypography.uiText(
                                        fontSize: 12,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                  if (item.receiptUrl.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    GestureDetector(
                                      onTap: () => _openUrl(item.receiptUrl),
                                      child: Text(
                                        'View bill photo →',
                                        style: AppTypography.uiText(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.forest,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Text(
                              '${item.isIncome ? '+' : '-'}₹${item.amount}',
                              style: AppTypography.uiText(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: item.isIncome ? AppColors.paidText : AppColors.danger,
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),

            // TAB 2: Documents Vault
            RefreshIndicator(
              onRefresh: () => layout.refresh(token: context.read<AuthProvider>().token),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (layout.documents.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: Text(
                          'No documents published yet.',
                          style: AppTypography.uiText(color: AppColors.muted),
                        ),
                      ),
                    )
                  else
                    for (final doc in layout.documents)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(15),
                        decoration: AppDecorations.softCard(radius: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: AppColors.chipBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.description_outlined,
                                color: AppColors.forest,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppColors.chipBg,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          doc.category,
                                          style: AppTypography.uiText(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.forest,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        doc.uploadedAt,
                                        style: AppTypography.uiText(
                                          fontSize: 11.5,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    doc.title,
                                    style: AppTypography.uiText(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  if (doc.description.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      doc.description,
                                      style: AppTypography.uiText(
                                        fontSize: 12.5,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                  if (doc.fileUrl.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    OutlinedButton.icon(
                                      onPressed: () => _openUrl(doc.fileUrl),
                                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                      label: const Text('Open / Download'),
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size(140, 36),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color bg;

  const _SummaryTile({
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.uiText(fontSize: 12, fontWeight: FontWeight.w600, color: color),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.uiText(fontSize: 20, fontWeight: FontWeight.w800, color: color),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.forest : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppColors.forest : AppColors.border),
        ),
        child: Text(
          label,
          style: AppTypography.uiText(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }
}
