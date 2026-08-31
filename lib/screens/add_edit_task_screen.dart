import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../models/category.dart';
import '../models/task.dart';
import '../providers/category_provider.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_utils.dart';
import '../widgets/app_scaffold.dart';

class AddEditTaskScreen extends HookWidget {
  final Task? initialTask;
  final String? initialDate;

  const AddEditTaskScreen({
    super.key,
    this.initialTask,
    this.initialDate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = initialTask != null;

    final categoryProvider = context.watch<CategoryProvider>();
    final availableCategories = categoryProvider.categories;

    // Controllers
    final titleController = useTextEditingController(text: initialTask?.title ?? '');
    final notesController = useTextEditingController(text: initialTask?.notes ?? '');

    // State
    final selectedCategory = useState<Category?>(null);
    final priority = useState<Priority>(initialTask?.priority ?? Priority.medium);
    final selectedDate = useState<DateTime>(
      initialTask != null
          ? AppDateUtils.fromDbDate(initialTask!.date)
          : (initialDate != null
              ? AppDateUtils.fromDbDate(initialDate!)
              : DateTime.now()),
    );
    final startTime = useState<TimeOfDay?>(
      AppDateUtils.parseTimeOfDay(initialTask?.startTime),
    );
    final endTime = useState<TimeOfDay?>(
      AppDateUtils.parseTimeOfDay(initialTask?.endTime),
    );

    // Validation error state
    final titleError = useState<String?>(null);
    final timeError = useState<String?>(null);
    final isSaving = useState<bool>(false);

    // Initialize category selection
    useEffect(() {
      final catId = initialTask?.categoryId;
      if (catId != null) {
        final matched = availableCategories.where((c) => c.id == catId);
        if (matched.isNotEmpty) {
          selectedCategory.value = matched.first;
        }
      }
      return null;
    }, [availableCategories]);

    // Date picker handler
    Future<void> pickDate() async {
      final picked = await showDatePicker(
        context: context,
        initialDate: selectedDate.value,
        firstDate: DateTime(2020),
        lastDate: DateTime(2040),
        builder: (ctx, child) {
          return Theme(
            data: theme.copyWith(
              colorScheme: theme.colorScheme.copyWith(
                primary: theme.colorScheme.primary,
              ),
            ),
            child: child!,
          );
        },
      );
      if (picked != null) {
        selectedDate.value = picked;
      }
    }

    // Start time picker handler
    Future<void> pickStartTime() async {
      final picked = await showTimePicker(
        context: context,
        initialTime: startTime.value ?? const TimeOfDay(hour: 9, minute: 0),
      );
      if (picked != null) {
        startTime.value = picked;
        timeError.value = null;
      }
    }

    // End time picker handler
    Future<void> pickEndTime() async {
      final picked = await showTimePicker(
        context: context,
        initialTime: endTime.value ??
            (startTime.value != null
                ? TimeOfDay(
                    hour: (startTime.value!.hour + 1) % 24,
                    minute: startTime.value!.minute,
                  )
                : const TimeOfDay(hour: 10, minute: 0)),
      );
      if (picked != null) {
        endTime.value = picked;
        timeError.value = null;
      }
    }

    // Validate and save
    Future<void> handleSave() async {
      final title = titleController.text.trim();
      titleError.value = null;
      timeError.value = null;

      if (title.isEmpty) {
        titleError.value = 'Task title is required';
        return;
      }

      // Check time ordering if both set
      if (startTime.value != null && endTime.value != null) {
        final startMinutes = startTime.value!.hour * 60 + startTime.value!.minute;
        final endMinutes = endTime.value!.hour * 60 + endTime.value!.minute;
        if (endMinutes <= startMinutes) {
          timeError.value = 'End time must be after start time';
          return;
        }
      }

      isSaving.value = true;

      try {
        final task = Task(
          id: initialTask?.id ?? const Uuid().v4(),
          title: title,
          notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
          categoryId: selectedCategory.value?.id,
          priority: priority.value,
          startTime: startTime.value != null
              ? AppDateUtils.formatTimeOfDayTo24h(startTime.value!)
              : null,
          endTime: endTime.value != null
              ? AppDateUtils.formatTimeOfDayTo24h(endTime.value!)
              : null,
          date: AppDateUtils.toDbDate(selectedDate.value),
          isCompleted: initialTask?.isCompleted ?? false,
          completedAt: initialTask?.completedAt,
        );

        final taskProvider = context.read<TaskProvider>();
        if (isEditing) {
          await taskProvider.updateTask(task);
        } else {
          await taskProvider.addTask(task);
        }

        if (context.mounted) {
          Navigator.pop(context, true);
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error saving task: $e')),
          );
        }
      } finally {
        isSaving.value = false;
      }
    }

    // Delete task handler
    Future<void> handleDelete() async {
      if (initialTask == null) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete Task'),
          content: Text('Are you sure you want to delete "${initialTask!.title}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete'),
            ),
          ],
        ),
      );

      if (confirm == true) {
        if (context.mounted) {
          await context.read<TaskProvider>().deleteTask(initialTask!.id);
          if (context.mounted) {
            Navigator.pop(context, true);
          }
        }
      }
    }

    return AppScaffold(
      titleText: isEditing ? 'Edit Task' : 'New Task',
      actions: [
        if (isEditing)
          IconButton(
            icon: Icon(
              Icons.delete_outline_rounded,
              color: theme.colorScheme.error,
            ),
            tooltip: 'Delete Task',
            onPressed: handleDelete,
          ),
      ],
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Title field
            TextField(
              controller: titleController,
              autofocus: !isEditing,
              textCapitalization: TextCapitalization.sentences,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                labelText: 'Task Title *',
                hintText: 'What needs to be done?',
                errorText: titleError.value,
                prefixIcon: const Icon(Icons.check_circle_outline_rounded),
              ),
              onChanged: (_) {
                if (titleError.value != null) titleError.value = null;
              },
            ),
            const SizedBox(height: AppSpacing.m),

            // Priority Selector (Segmented Button)
            Text(
              'Priority',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            SegmentedButton<Priority>(
              segments: const [
                ButtonSegment(
                  value: Priority.low,
                  label: Text('Low'),
                  icon: Icon(Icons.arrow_downward_rounded, size: 16),
                ),
                ButtonSegment(
                  value: Priority.medium,
                  label: Text('Medium'),
                  icon: Icon(Icons.remove_rounded, size: 16),
                ),
                ButtonSegment(
                  value: Priority.high,
                  label: Text('High'),
                  icon: Icon(Icons.arrow_upward_rounded, size: 16),
                ),
              ],
              selected: {priority.value},
              onSelectionChanged: (set) => priority.value = set.first,
            ),
            const SizedBox(height: AppSpacing.m),

            // Category selector dropdown
            Text(
              'Category',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            DropdownButtonFormField<String?>(
              initialValue: selectedCategory.value?.id,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.folder_outlined),
                hintText: 'No Category',
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('No Category'),
                ),
                ...availableCategories.map(
                  (cat) => DropdownMenuItem<String?>(
                    value: cat.id,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: cat.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.s),
                        Text(cat.name),
                      ],
                    ),
                  ),
                ),
              ],
              onChanged: (catId) {
                if (catId == null) {
                  selectedCategory.value = null;
                } else {
                  selectedCategory.value =
                      availableCategories.firstWhere((c) => c.id == catId);
                }
              },
            ),
            const SizedBox(height: AppSpacing.m),

            // Date picker field
            Text(
              'Date',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            InkWell(
              onTap: pickDate,
              borderRadius: BorderRadius.circular(AppRadius.card),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: 14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Text(
                      DateFormat('EEEE, MMMM d, yyyy').format(selectedDate.value),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.edit_calendar_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.m),

            // Time schedule (Start time - End time)
            Text(
              'Schedule (Optional)',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                // Start Time
                Expanded(
                  child: InkWell(
                    onTap: pickStartTime,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: 14),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        border: Border.all(color: theme.colorScheme.outlineVariant),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.access_time_rounded,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: AppSpacing.s),
                          Expanded(
                            child: Text(
                              startTime.value != null
                                  ? startTime.value!.format(context)
                                  : 'Start Time',
                              style: TextStyle(
                                color: startTime.value != null
                                    ? theme.colorScheme.onSurface
                                    : theme.colorScheme.onSurfaceVariant,
                                fontWeight: startTime.value != null
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (startTime.value != null)
                            GestureDetector(
                              onTap: () => startTime.value = null,
                              child: Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s),
                // End Time
                Expanded(
                  child: InkWell(
                    onTap: pickEndTime,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m, vertical: 14),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        border: Border.all(color: theme.colorScheme.outlineVariant),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.timelapse_rounded,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: AppSpacing.s),
                          Expanded(
                            child: Text(
                              endTime.value != null
                                  ? endTime.value!.format(context)
                                  : 'End Time',
                              style: TextStyle(
                                color: endTime.value != null
                                    ? theme.colorScheme.onSurface
                                    : theme.colorScheme.onSurfaceVariant,
                                fontWeight: endTime.value != null
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                          if (endTime.value != null)
                            GestureDetector(
                              onTap: () => endTime.value = null,
                              child: Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (timeError.value != null) ...[
              const SizedBox(height: 6),
              Text(
                timeError.value!,
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.m),

            // Notes field
            TextField(
              controller: notesController,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Notes (Optional)',
                hintText: 'Add details, checklist, links...',
                alignLabelWithHint: true,
                prefixIcon: Padding(
                  padding: EdgeInsets.only(bottom: 56),
                  child: Icon(Icons.notes_rounded),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),

            // Save Button
            FilledButton(
              onPressed: isSaving.value ? null : handleSave,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: isSaving.value
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(isEditing ? 'Save Changes' : 'Create Task'),
            ),
          ],
        ),
      ),
    );
  }
}
