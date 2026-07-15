import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/models/contact.dart';
import '../../core/providers/contact_provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/app_spacing.dart';
import '../../app/bottom_nav_bar.dart';
import '../../app/routes.dart';
import '../../shared/widgets/app_card.dart';
import '../../core/services/contact_service.dart';

class ContactsScreen extends ConsumerStatefulWidget {
  const ContactsScreen({super.key});

  @override
  ConsumerState<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends ConsumerState<ContactsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.toLowerCase());
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final asyncContacts = ref.watch(contactsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearchBar(),
            _buildTabs(),
            Expanded(
              child: asyncContacts.when(
                data: (contacts) {
                  final filtered = contacts.where((c) {
                    if (c.isArchived) return false;
                    final matchesSearch = c.name.toLowerCase().contains(_searchQuery) ||
                        c.knownNumbers.any((n) => n.contains(_searchQuery));
                    return matchesSearch;
                  }).toList();

                  return TabBarView(
                    controller: _tabController,
                    children: [
                      _buildContactList(filtered, 'person'),
                      _buildContactList(filtered, 'merchant'),
                      _buildContactList(filtered, 'agent'),
                    ],
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, st) => Center(child: Text('Erreur: $e')),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentRoute: Routes.contacts),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Mes Contacts', style: AppTypography.displayLarge.copyWith(fontSize: 28)),
          Text('Gère tes relations Mobile Money', style: AppTypography.bodyRegular),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: TextField(
          controller: _searchController,
          style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: 'Rechercher un nom ou un numéro...',
            hintStyle: AppTypography.bodyRegular.copyWith(color: AppColors.textMuted),
            prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: Colors.black,
        unselectedLabelColor: AppColors.textSecondary,
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(text: 'Personnes'),
          Tab(text: 'Marchands'),
          Tab(text: 'Agents'),
        ],
      ),
    );
  }

  Widget _buildContactList(List<Contact> allContacts, String type) {
    final list = allContacts.where((c) => c.contactType == type).toList()
      ..sort((a, b) => b.lastSeen.compareTo(a.lastSeen));

    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              type == 'person' ? Icons.person_outline : type == 'merchant' ? Icons.store_outlined : Icons.support_agent_outlined,
              size: 64,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Aucun contact trouvé', style: AppTypography.bodyRegular.copyWith(color: AppColors.textMuted)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: list.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final contact = list[index];
        return Dismissible(
          key: Key(contact.id),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: AppColors.danger.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.archive_outlined, color: AppColors.danger),
          ),
          onDismissed: (_) => ContactService.archiveContact(contact.id),
          child: AppCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              contentPadding: const EdgeInsets.all(AppSpacing.md),
              leading: CircleAvatar(
                backgroundColor: AppColors.surfaceLight,
                child: Text(
                  contact.name.substring(0, 1).toUpperCase(),
                  style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.bold),
                ),
              ),
              title: Text(contact.name, style: AppTypography.bodyRegular.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              subtitle: Text(contact.knownNumbers.first, style: AppTypography.bodyRegular.copyWith(fontSize: 12)),
              trailing: _buildOperatorBadge(contact.operator),
              onTap: () => Navigator.pushNamed(
                context,
                Routes.contactDetail,
                arguments: contact.id,
              ),
            ),
          ).animate().fadeIn(delay: (index * 50).ms).slideY(begin: 0.1, end: 0),
        );
      },
    );
  }

  Widget _buildOperatorBadge(String op) {
    if (op == 'both') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _circleBadge(AppColors.orangeMoney),
          const SizedBox(width: 2),
          _circleBadge(AppColors.moovMoney),
        ],
      );
    }
    return _circleBadge(
      op == 'orange' ? AppColors.orangeMoney : op == 'moov' ? AppColors.moovMoney : Colors.grey,
    );
  }

  Widget _circleBadge(Color color) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
