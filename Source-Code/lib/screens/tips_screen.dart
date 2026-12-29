import 'package:flutter/material.dart';

import '../utilities/design_tokens.dart';
import '../widgets/app_card.dart';

class TipsScreen extends StatelessWidget {
  const TipsScreen({super.key});

  static const _categories = <_TipCategory>[
    _TipCategory(
      title: 'Build a balanced plate',
      icon: Icons.restaurant_menu_rounded,
      tips: [
        'Pair a protein source with whole grains or fruit.',
        'Add a fruit or vegetable for color and variety.',
        'Choose foods that fit your preferences and routine.',
      ],
    ),
    _TipCategory(
      title: 'Quick breakfast ideas',
      icon: Icons.lightbulb_outline_rounded,
      tips: [
        'Oatmeal topped with fruit, nuts, or seeds.',
        'Whole-grain toast with eggs and sliced vegetables.',
        'Plain yogurt with fruit and a small handful of oats.',
        'Prepare overnight oats the evening before a busy morning.',
      ],
    ),
    _TipCategory(
      title: 'Hydration',
      icon: Icons.water_drop_outlined,
      tips: [
        'Keep a glass of water with your breakfast.',
        'Drink according to your thirst and daily routine.',
        'Unsweetened tea can be another breakfast-time option.',
      ],
    ),
    _TipCategory(
      title: 'Make mornings easier',
      icon: Icons.schedule_rounded,
      tips: [
        'Set out shelf-stable ingredients the night before.',
        'Keep a few simple options available for busy days.',
        'A small, repeatable routine can make breakfast easier to remember.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Healthy breakfast tips')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      color: DesignColors.green,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        'These are general educational suggestions, not '
                        'medical advice. Nutrition needs vary from person '
                        'to person.',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              ..._categories.map(
                (category) => _buildCategory(context, category),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategory(BuildContext context, _TipCategory category) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: ExpansionTile(
          leading: Icon(
            category.icon,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: Text(category.title),
          childrenPadding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          children: category.tips
              .map(
                (tip) => Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: DesignColors.green,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: Text(tip)),
                    ],
                  ),
                ),
              )
              .toList(growable: false),
        ),
      ),
    );
  }
}

class _TipCategory {
  const _TipCategory({
    required this.title,
    required this.icon,
    required this.tips,
  });

  final String title;
  final IconData icon;
  final List<String> tips;
}
