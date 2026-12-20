import 'package:material_ui/material_ui.dart';
import '../models/community_models.dart';
import '../theme/app_theme.dart';

typedef VotePollCallback = Future<bool> Function(
  String pollId,
  int optionIndex,
  String? comment,
);

typedef AgreeCommentCallback = Future<void> Function(
  String pollId,
  String commentSiteNo,
);

/// Full interactive poll card with Vote-to-Reveal, animated results bars,
/// quorum progress meter, optional suggestion note, Neighbor Voices with Agree,
/// and official Committee Decision stamp on closed polls.
class InteractivePollCard extends StatefulWidget {
  final CommunityPoll poll;
  final String residentSiteNo;
  final bool canVote;
  final VotePollCallback onCastVote;
  final AgreeCommentCallback onAgreeComment;

  const InteractivePollCard({
    super.key,
    required this.poll,
    required this.residentSiteNo,
    this.canVote = true,
    required this.onCastVote,
    required this.onAgreeComment,
  });

  @override
  State<InteractivePollCard> createState() => _InteractivePollCardState();
}

class _InteractivePollCardState extends State<InteractivePollCard> {
  int? _draftOption;
  bool _isEditing = false;
  bool _submitting = false;
  bool _voicesExpanded = false;
  late final TextEditingController _commentCtrl;

  @override
  void initState() {
    super.initState();
    _commentCtrl = TextEditingController(text: widget.poll.myComment);
    _draftOption = widget.poll.myVoteIndex;
    _voicesExpanded = widget.poll.shouldShowResults && widget.poll.comments.isNotEmpty;
  }

  @override
  void didUpdateWidget(covariant InteractivePollCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.poll.id != widget.poll.id) {
      _draftOption = widget.poll.myVoteIndex;
      _commentCtrl.text = widget.poll.myComment;
      _isEditing = false;
    } else if (!_isEditing && oldWidget.poll.myComment != widget.poll.myComment) {
      _commentCtrl.text = widget.poll.myComment;
    }
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitVote() async {
    final chosen = _draftOption;
    if (chosen == null || _submitting) return;
    setState(() => _submitting = true);
    final ok = await widget.onCastVote(
      widget.poll.id,
      chosen,
      _commentCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _submitting = false;
      if (ok) {
        _isEditing = false;
        if (widget.poll.comments.isNotEmpty || _commentCtrl.text.trim().isNotEmpty) {
          _voicesExpanded = true;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final poll = widget.poll;
    final canVote = widget.canVote;
    final showResults = !canVote || (poll.shouldShowResults && !_isEditing);
    final leadingIdx = poll.leadingOptionIndex;
    final remainingForQuorum = (poll.quorumTarget - poll.totalVotes).clamp(0, 9999);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.softCard(radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top badges: category + status + closing date
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.chipBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  poll.category,
                  style: AppTypography.uiText(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: poll.isOpen ? AppColors.paidBg : AppColors.dueBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      poll.isOpen ? Icons.how_to_vote_outlined : Icons.lock_outline_rounded,
                      size: 12,
                      color: poll.isOpen ? AppColors.paidText : AppColors.dueText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      poll.isOpen ? 'Open · 1 Vote / Site' : 'Closed',
                      style: AppTypography.uiText(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: poll.isOpen ? AppColors.paidText : AppColors.dueText,
                      ),
                    ),
                  ],
                ),
              ),
              if (poll.closesOn.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.schedule_rounded, size: 13, color: AppColors.muted),
                    const SizedBox(width: 4),
                    Text(
                      poll.isOpen ? 'Closes ${poll.closesOn}' : 'Closed ${poll.closesOn}',
                      style: AppTypography.uiText(fontSize: 11.5, color: AppColors.muted),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 11),

          // Question & Description
          Text(
            poll.question,
            style: AppTypography.displayTitle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
              letterSpacing: -0.25,
              height: 1.28,
            ),
          ),
          if (poll.description.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              poll.description,
              style: AppTypography.uiText(
                fontSize: 12.5,
                color: AppColors.muted,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 12),

          // Participation / Quorum Progress Meter
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.surfaceBg,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      poll.quorumReached
                          ? Icons.verified_rounded
                          : Icons.groups_outlined,
                      size: 15,
                      color: poll.quorumReached ? AppColors.forest : AppColors.forestSoft,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${poll.totalVotes} / ${poll.quorumTarget} sites voted',
                      style: AppTypography.uiText(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      poll.quorumReached
                          ? 'Quorum reached'
                          : '$remainingForQuorum more for quorum',
                      style: AppTypography.uiText(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: poll.quorumReached ? AppColors.paidText : AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: poll.quorumProgress),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (_, val, _) => LinearProgressIndicator(
                      value: val,
                      minHeight: 5,
                      backgroundColor: AppColors.border,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        poll.quorumReached ? AppColors.forest : AppColors.forestSoft,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Tenant View-Only notice
          if (!canVote) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.chipBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.visibility_outlined, size: 15, color: AppColors.forest),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'View-only · 1 vote per BDA site (verified Plot Owners only).',
                      style: AppTypography.uiText(
                        fontSize: 11.8,
                        fontWeight: FontWeight.w500,
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Hint strip before voting
          if (!showResults) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E8),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF3DFA8)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.visibility_outlined,
                    size: 15,
                    color: Color(0xFF9A5B00),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      _isEditing
                          ? 'Pick your updated choice below and save.'
                          : 'Tap an option below to vote & reveal live results.',
                      style: AppTypography.uiText(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF8A5200),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Options list (Interactive selection OR Animated live results)
          for (var i = 0; i < poll.options.length; i++) ...[
            if (!showResults)
              _SelectableOptionTile(
                label: poll.options[i],
                selected: _draftOption == i,
                onTap: () => setState(() => _draftOption = i),
              )
            else
              _AnimatedResultOptionTile(
                label: poll.options[i],
                votes: i < poll.counts.length ? poll.counts[i] : 0,
                totalVotes: poll.totalVotes,
                isMyVote: poll.myVoteIndex == i,
                isLeading: leadingIdx == i,
              ),
            const SizedBox(height: 8),
          ],

          // Animated confirmation + optional 1-line suggestion tray when selecting an option
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: (!showResults && _draftOption != null)
                ? Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.paidBg.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.forest.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Optional note for neighbors',
                          style: AppTypography.uiText(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.forest,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: _commentCtrl,
                          maxLength: 160,
                          maxLines: 2,
                          minLines: 1,
                          style: AppTypography.uiText(fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'Share a quick suggestion (e.g. start near Block B)',
                            hintStyle: AppTypography.uiText(
                              fontSize: 12,
                              color: AppColors.muted,
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            counterText: '',
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: AppColors.border),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(color: AppColors.border),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (_isEditing) ...[
                              TextButton(
                                onPressed: _submitting
                                    ? null
                                    : () => setState(() {
                                          _isEditing = false;
                                          _draftOption = poll.myVoteIndex;
                                          _commentCtrl.text = poll.myComment;
                                        }),
                                child: Text(
                                  'Cancel',
                                  style: AppTypography.uiText(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _submitting ? null : _submitVote,
                                icon: _submitting
                                    ? const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(Icons.check_circle_outline_rounded, size: 17),
                                label: Text(
                                  _isEditing ? 'Update Site Vote' : 'Cast Site Vote',
                                  style: AppTypography.uiText(
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.forest,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 11),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // Post-vote action strip (Your Site Voted + Change Vote)
          if (canVote && showResults && poll.hasVoted && poll.isOpen) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.verified_user_outlined, size: 15, color: AppColors.paidText),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    widget.residentSiteNo.isNotEmpty
                        ? 'Site ${widget.residentSiteNo} voted'
                        : 'Your site vote is recorded',
                    style: AppTypography.uiText(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.paidText,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _isEditing = true;
                      _draftOption = poll.myVoteIndex;
                      _commentCtrl.text = poll.myComment;
                    });
                  },
                  icon: const Icon(Icons.edit_outlined, size: 14, color: AppColors.forest),
                  label: Text(
                    'Change vote',
                    style: AppTypography.uiText(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.forest,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ],

          // Official Committee Decision Stamp (Closed Polls)
          if (!poll.isOpen && poll.outcomeSummary.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.paidBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.forest.withValues(alpha: 0.35)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.workspace_premium_rounded,
                    size: 20,
                    color: AppColors.forest,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Committee Decision',
                          style: AppTypography.uiText(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.forest,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          poll.outcomeSummary,
                          style: AppTypography.uiText(
                            fontSize: 12.5,
                            color: AppColors.ink,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Neighbor Voices (Collapsible comments + Agree button)
          if (poll.comments.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 6),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _voicesExpanded = !_voicesExpanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                child: Row(
                  children: [
                    const Icon(
                      Icons.forum_outlined,
                      size: 16,
                      color: AppColors.forest,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Neighbor Voices (${poll.comments.length})',
                      style: AppTypography.uiText(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.forest,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      _voicesExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 20,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: _voicesExpanded
                  ? Column(
                      children: [
                        const SizedBox(height: 4),
                        for (final c in poll.comments)
                          _NeighborVoiceTile(
                            comment: c,
                            onAgree: () => widget.onAgreeComment(poll.id, c.siteNo),
                          ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }
}

class _SelectableOptionTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SelectableOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
        decoration: BoxDecoration(
          color: selected ? AppColors.paidBg.withValues(alpha: 0.65) : AppColors.surfaceBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.forest : AppColors.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 20,
              color: selected ? AppColors.forest : AppColors.muted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: AppTypography.uiText(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ),
            if (selected)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.forest,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'Selected',
                  style: AppTypography.uiText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedResultOptionTile extends StatelessWidget {
  final String label;
  final int votes;
  final int totalVotes;
  final bool isMyVote;
  final bool isLeading;

  const _AnimatedResultOptionTile({
    required this.label,
    required this.votes,
    required this.totalVotes,
    required this.isMyVote,
    required this.isLeading,
  });

  @override
  Widget build(BuildContext context) {
    final pct = totalVotes > 0 ? votes / totalVotes : 0.0;
    final pctText = '${(pct * 100).round()}%';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isMyVote ? AppColors.paidBg.withValues(alpha: 0.55) : AppColors.surfaceBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isMyVote ? AppColors.forest : AppColors.border,
          width: isMyVote ? 1.6 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isMyVote
                    ? Icons.check_circle_rounded
                    : (isLeading ? Icons.emoji_events_outlined : Icons.circle_outlined),
                size: 18,
                color: isMyVote
                    ? AppColors.forest
                    : (isLeading ? const Color(0xFFB57600) : AppColors.muted),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      label,
                      style: AppTypography.uiText(
                        fontSize: 13.5,
                        fontWeight: isMyVote || isLeading ? FontWeight.w700 : FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    if (isLeading)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF2CE),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Leading',
                          style: AppTypography.uiText(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF9A5B00),
                          ),
                        ),
                      ),
                    if (isMyVote)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.forest,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Your vote',
                          style: AppTypography.uiText(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$votes ($pctText)',
                style: AppTypography.uiText(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: isMyVote ? AppColors.forest : AppColors.ink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: pct),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (_, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 7,
                backgroundColor: AppColors.border,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isMyVote
                      ? AppColors.forest
                      : (isLeading ? const Color(0xFF2D6A4F) : AppColors.forestSoft),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NeighborVoiceTile extends StatelessWidget {
  final PollComment comment;
  final VoidCallback onAgree;

  const _NeighborVoiceTile({
    required this.comment,
    required this.onAgree,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surfaceBg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.chipBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Site ${comment.siteNo}',
                  style: AppTypography.uiText(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forest,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  comment.residentName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.uiText(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: onAgree,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: comment.iUpvoted ? AppColors.forest : Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: comment.iUpvoted ? AppColors.forest : AppColors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        comment.iUpvoted
                            ? Icons.thumb_up_alt_rounded
                            : Icons.thumb_up_off_alt_rounded,
                        size: 12,
                        color: comment.iUpvoted ? Colors.white : AppColors.forest,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Agree${comment.upvotesCount > 0 ? ' · ${comment.upvotesCount}' : ''}',
                        style: AppTypography.uiText(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: comment.iUpvoted ? Colors.white : AppColors.forest,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (comment.optionLabel.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              'Voted: ${comment.optionLabel}',
              style: AppTypography.uiText(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.forestSoft,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            comment.comment,
            style: AppTypography.uiText(
              fontSize: 12.5,
              color: AppColors.ink,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact interactive Quick-Vote card displayed right on the Home screen
/// so site owners can vote in 2 taps and jump straight to full discussion.
class HomeQuickPollCard extends StatefulWidget {
  final CommunityPoll poll;
  final bool canVote;
  final VotePollCallback onCastVote;
  final VoidCallback onOpenAllPolls;

  const HomeQuickPollCard({
    super.key,
    required this.poll,
    this.canVote = true,
    required this.onCastVote,
    required this.onOpenAllPolls,
  });

  @override
  State<HomeQuickPollCard> createState() => _HomeQuickPollCardState();
}

class _HomeQuickPollCardState extends State<HomeQuickPollCard> {
  int? _draftOption;
  bool _submitting = false;

  Future<void> _submit() async {
    final chosen = _draftOption;
    if (chosen == null || _submitting) return;
    setState(() => _submitting = true);
    await widget.onCastVote(widget.poll.id, chosen, null);
    if (!mounted) return;
    setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    final poll = widget.poll;
    final canVote = widget.canVote;
    final showResults = !canVote || poll.shouldShowResults;
    final leadingIdx = poll.leadingOptionIndex;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: AppDecorations.softCard(radius: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.paidBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.poll_outlined, size: 13, color: AppColors.paidText),
                    const SizedBox(width: 4),
                    Text(
                      !canVote
                          ? 'Live Poll · View Only'
                          : (poll.hasVoted ? 'Voted · Live Results' : 'Quick Vote · 10 sec'),
                      style: AppTypography.uiText(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.paidText,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                '${poll.totalVotes} / ${poll.quorumTarget} sites',
                style: AppTypography.uiText(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            poll.question,
            style: AppTypography.uiText(
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < poll.options.length; i++) ...[
            if (!showResults)
              _SelectableOptionTile(
                label: poll.options[i],
                selected: _draftOption == i,
                onTap: () => setState(() => _draftOption = i),
              )
            else
              _AnimatedResultOptionTile(
                label: poll.options[i],
                votes: i < poll.counts.length ? poll.counts[i] : 0,
                totalVotes: poll.totalVotes,
                isMyVote: poll.myVoteIndex == i,
                isLeading: leadingIdx == i,
              ),
            const SizedBox(height: 7),
          ],
          if (!showResults && _draftOption != null) ...[
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.how_to_vote_rounded, size: 16),
                label: Text(
                  'Cast Vote & Reveal Results',
                  style: AppTypography.uiText(
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.forest,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                ),
              ),
            ),
          ],
          const SizedBox(height: 4),
          Row(
            children: [
              if (poll.comments.isNotEmpty)
                Text(
                  '${poll.comments.length} neighbor voices',
                  style: AppTypography.uiText(fontSize: 12, color: AppColors.muted),
                ),
              const Spacer(),
              TextButton.icon(
                onPressed: widget.onOpenAllPolls,
                icon: const Icon(Icons.forum_outlined, size: 15, color: AppColors.forest),
                label: Text(
                  'Discussion & all polls',
                  style: AppTypography.uiText(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
