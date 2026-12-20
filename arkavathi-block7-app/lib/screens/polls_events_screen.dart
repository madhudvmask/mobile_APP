import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/community_models.dart';
import '../providers/auth_provider.dart';
import '../providers/layout_provider.dart';
import '../providers/locale_provider.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../widgets/interactive_poll_card.dart';

enum _PollFilter { all, active, voted, closed }

class PollsEventsScreen extends StatefulWidget {
  const PollsEventsScreen({super.key});

  @override
  State<PollsEventsScreen> createState() => _PollsEventsScreenState();
}

class _PollsEventsScreenState extends State<PollsEventsScreen> {
  _PollFilter _filter = _PollFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final token = context.read<AuthProvider>().token;
      context.read<LayoutProvider>().refresh(token: token);
    });
  }

  Future<bool> _castVote(String pollId, int optionIndex, String? comment) async {
    final auth = context.read<AuthProvider>();
    final ok = await context.read<LayoutProvider>().votePoll(
      pollId: pollId,
      optionIndex: optionIndex,
      comment: comment,
      token: auth.token,
      localSiteNo: auth.resident?.siteNo ?? '',
      localResidentName: auth.resident?.name ?? '',
    );
    if (!mounted) return ok;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Your site vote has been recorded!'
              : 'Could not submit your vote right now.',
        ),
      ),
    );
    return ok;
  }

  Future<void> _agreeComment(String pollId, String commentSiteNo) async {
    final token = context.read<AuthProvider>().token;
    await context.read<LayoutProvider>().togglePollCommentAgree(
      pollId: pollId,
      commentSiteNo: commentSiteNo,
      token: token,
    );
  }

  List<CommunityPoll> _filteredPolls(List<CommunityPoll> all) {
    switch (_filter) {
      case _PollFilter.all:
        return all;
      case _PollFilter.active:
        return all.where((p) => p.isOpen).toList();
      case _PollFilter.voted:
        return all.where((p) => p.hasVoted).toList();
      case _PollFilter.closed:
        return all.where((p) => !p.isOpen).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = context.watch<LayoutProvider>();
    final loc = context.watch<LocaleProvider>();
    final auth = context.watch<AuthProvider>();
    final token = auth.token;
    final siteNo = auth.resident?.siteNo ?? '';

    final allPolls = layout.polls;
    final openCount = allPolls.where((p) => p.isOpen).length;
    final votedCount = allPolls.where((p) => p.hasVoted).length;
    final closedCount = allPolls.where((p) => !p.isOpen).length;
    final visiblePolls = _filteredPolls(allPolls);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.surfaceBg,
        appBar: AppBar(
          title: Text(loc.t('polls_events')),
          bottom: TabBar(
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: [
              Tab(text: loc.t('polls')),
              Tab(text: loc.t('events')),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // TAB 1: Interactive Community Polls (1 vote per site)
            RefreshIndicator(
              onRefresh: () => layout.refresh(token: token),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Participation header card
                  Container(
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.forestHeader, AppColors.forestSoft],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.how_to_vote_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                auth.isOwner ? 'Your Plot, Your Voice' : 'Community Polls',
                                style: AppTypography.displayTitle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                auth.isOwner
                                    ? '$openCount active · $votedCount voted${siteNo.isNotEmpty ? ' by Site $siteNo' : ''} · $closedCount decided'
                                    : 'View-only for Tenants · Voting is 1 vote per BDA site (Plot Owners only)',
                                style: AppTypography.uiText(
                                  fontSize: 12,
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        _FilterChipButton(
                          label: 'All (${allPolls.length})',
                          selected: _filter == _PollFilter.all,
                          onTap: () => setState(() => _filter = _PollFilter.all),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipButton(
                          label: 'Active ($openCount)',
                          selected: _filter == _PollFilter.active,
                          onTap: () => setState(() => _filter = _PollFilter.active),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipButton(
                          label: 'Voted ($votedCount)',
                          selected: _filter == _PollFilter.voted,
                          onTap: () => setState(() => _filter = _PollFilter.voted),
                        ),
                        const SizedBox(width: 8),
                        _FilterChipButton(
                          label: 'Closed ($closedCount)',
                          selected: _filter == _PollFilter.closed,
                          onTap: () => setState(() => _filter = _PollFilter.closed),
                        ),
                      ],
                    ),
                  ),

                  if (visiblePolls.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: Text(
                          'No polls match this filter right now.',
                          style: AppTypography.uiText(color: AppColors.muted),
                        ),
                      ),
                    )
                  else
                    for (final poll in visiblePolls)
                      InteractivePollCard(
                        poll: poll,
                        residentSiteNo: siteNo,
                        canVote: auth.isOwner,
                        onCastVote: _castVote,
                        onAgreeComment: _agreeComment,
                      ),
                ],
              ),
            ),

            // TAB 2: Events & Photo Gallery
            RefreshIndicator(
              onRefresh: () => layout.refresh(token: token),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (layout.events.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: Text(
                          'No events posted yet.',
                          style: AppTypography.uiText(color: AppColors.muted),
                        ),
                      ),
                    )
                  else
                    for (final ev in layout.events)
                      Container(
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: AppDecorations.softCard(radius: 16),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (ev.photoUrl.isNotEmpty)
                              Image.network(
                                ApiService.resolveImageUrl(ev.photoUrl),
                                height: 170,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const SizedBox.shrink(),
                              ),
                            Padding(
                              padding: const EdgeInsets.all(15),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppColors.chipBg,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          ev.category,
                                          style: AppTypography.uiText(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.forest,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          ev.eventDate,
                                          style: AppTypography.uiText(
                                            fontSize: 12,
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    ev.title,
                                    style: AppTypography.uiText(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  if (ev.location.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Icon(Icons.location_on_outlined, size: 15, color: AppColors.forest),
                                        const SizedBox(width: 4),
                                        Text(
                                          ev.location,
                                          style: AppTypography.uiText(
                                            fontSize: 12.5,
                                            color: AppColors.forest,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  if (ev.description.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      ev.description,
                                      style: AppTypography.uiText(
                                        fontSize: 13,
                                        color: AppColors.muted,
                                        height: 1.4,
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

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.forest : Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppColors.forest : AppColors.border,
          ),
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
