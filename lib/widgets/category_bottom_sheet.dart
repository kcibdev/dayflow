import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:uuid/uuid.dart';

import '../models/category.dart';
import '../theme/app_theme.dart';
import '../utils/contrast_utils.dart';

enum ColorSelectionMode { autoGenerate, custom }

class CategoryBottomSheet extends HookWidget {
  final Category? initialCategory;
  final Function(Category) onSave;

  const CategoryBottomSheet({
    super.key,
    this.initialCategory,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    Category? initialCategory,
    required Function(Category) onSave,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).bottomSheetTheme.backgroundColor,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: CategoryBottomSheet(
          initialCategory: initialCategory,
          onSave: onSave,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = initialCategory != null;

    final nameController = useTextEditingController(
      text: initialCategory?.name ?? '',
    );
    final mode = useState<ColorSelectionMode>(
      isEditing ? ColorSelectionMode.custom : ColorSelectionMode.autoGenerate,
    );

    // Initial color state
    final selectedColor = useState<Color>(
      initialCategory != null
          ? initialCategory!.color
          : const Color(0xFF4F6BFF),
    );

    // Error state
    final errorMessage = useState<String?>(null);

    // Preset palette colors for easy custom picking
    final customPresets = useMemoized(() => const [
      Color(0xFF4F6BFF), // Indigo
      Color(0xFF2563EB), // Blue
      Color(0xFF0D9488), // Teal
      Color(0xFF10B981), // Emerald
      Color(0xFF16A34A), // Green
      Color(0xFFD97706), // Amber
      Color(0xFFEA580C), // Orange
      Color(0xFFDC2626), // Red
      Color(0xFFDB2777), // Pink
      Color(0xFF9333EA), // Purple
      Color(0xFF6366F1), // Violet
      Color(0xFF475569), // Slate
    ]);

    // Live contrast ratios
    final ratioWhite = useMemoized(
      () => ContrastUtils.contrastRatio(selectedColor.value, Colors.white),
      [selectedColor.value],
    );
    final ratioBlack = useMemoized(
      () => ContrastUtils.contrastRatio(selectedColor.value, Colors.black),
      [selectedColor.value],
    );
    final whitePass = ContrastUtils.isWcagAaPass(ratioWhite);
    final blackPass = ContrastUtils.isWcagAaPass(ratioBlack);

    final optimalTextColor = ContrastUtils.optimalTextColor(selectedColor.value);

    void generateNewColor() {
      final result = ContrastUtils.generateAccessibleColor();
      selectedColor.value = result.color;
    }

    void handleSave() {
      final name = nameController.text.trim();
      if (name.isEmpty) {
        errorMessage.value = 'Please enter a category name';
        return;
      }

      final category = Category(
        id: initialCategory?.id ?? const Uuid().v4(),
        name: name,
        colorHex: ContrastUtils.toHex(selectedColor.value),
      );

      onSave(category);
      Navigator.pop(context);
    }

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.l,
          AppSpacing.s,
          AppSpacing.l,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title
            Text(
              isEditing ? 'Edit Category' : 'New Category',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.m),

            // Name field
            TextField(
              controller: nameController,
              autofocus: !isEditing,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Category Name',
                hintText: 'e.g. Work, Personal, Fitness',
                errorText: errorMessage.value,
                prefixIcon: const Icon(Icons.label_outline_rounded),
              ),
              onChanged: (_) {
                if (errorMessage.value != null) {
                  errorMessage.value = null;
                }
              },
            ),
            const SizedBox(height: AppSpacing.l),

            // Mode selector (Auto-generate vs Custom)
            SegmentedButton<ColorSelectionMode>(
              segments: const [
                ButtonSegment(
                  value: ColorSelectionMode.autoGenerate,
                  icon: Icon(Icons.auto_awesome_rounded, size: 18),
                  label: Text('Auto-generate'),
                ),
                ButtonSegment(
                  value: ColorSelectionMode.custom,
                  icon: Icon(Icons.palette_outlined, size: 18),
                  label: Text('Custom'),
                ),
              ],
              selected: {mode.value},
              onSelectionChanged: (set) => mode.value = set.first,
            ),
            const SizedBox(height: AppSpacing.l),

            // Mode Content
            if (mode.value == ColorSelectionMode.autoGenerate) ...[
              OutlinedButton.icon(
                onPressed: generateNewColor,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Generate Accessible Color'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ] else ...[
              // Custom presets grid
              Text(
                'Select Swatch',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.s),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: customPresets.map((color) {
                  final isSelected = selectedColor.value == color;
                  return GestureDetector(
                    onTap: () => selectedColor.value = color,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? theme.colorScheme.onSurface
                              : Colors.transparent,
                          width: 2.5,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: color.withAlpha(100),
                                  blurRadius: 6,
                                  spreadRadius: 1,
                                )
                              ]
                            : null,
                      ),
                      child: isSelected
                          ? Icon(
                              Icons.check_rounded,
                              size: 20,
                              color: ContrastUtils.optimalTextColor(color),
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: AppSpacing.l),

            // Live Preview Chip & WCAG Contrast Metrics
            Container(
              padding: const EdgeInsets.all(AppSpacing.m),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Live Preview & Contrast Analysis',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s),

                  // Chip Preview
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.m,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: selectedColor.value,
                      borderRadius: BorderRadius.circular(AppRadius.chip),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.folder_rounded,
                          size: 16,
                          color: optimalTextColor,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          nameController.text.trim().isEmpty
                              ? 'Category Name'
                              : nameController.text.trim(),
                          style: TextStyle(
                            color: optimalTextColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppSpacing.m),

                  // Contrast Indicators (White & Black)
                  Row(
                    children: [
                      Expanded(
                        child: _ContrastBadge(
                          label: 'vs White text',
                          ratio: ratioWhite,
                          passes: whitePass,
                          textColor: Colors.white,
                          bgColor: const Color(0xFF374151),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.s),
                      Expanded(
                        child: _ContrastBadge(
                          label: 'vs Black text',
                          ratio: ratioBlack,
                          passes: blackPass,
                          textColor: Colors.black,
                          bgColor: const Color(0xFFF3F4F6),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.xl),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: AppSpacing.m),
                Expanded(
                  child: FilledButton(
                    onPressed: handleSave,
                    child: Text(isEditing ? 'Save Changes' : 'Create Category'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ContrastBadge extends StatelessWidget {
  final String label;
  final double ratio;
  final bool passes;
  final Color textColor;
  final Color bgColor;

  const _ContrastBadge({
    required this.label,
    required this.ratio,
    required this.passes,
    required this.textColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: textColor,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${ratio.toStringAsFixed(1)}:1',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: passes
                      ? const Color(0xFF10B981)
                      : const Color(0xFFEF4444),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  passes ? 'AA PASS' : 'FAIL',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
