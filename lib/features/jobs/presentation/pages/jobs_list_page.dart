import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/route_names.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../data/models/job_model.dart';
import '../cubit/jobs_list_cubit.dart';
import '../widgets/job_card.dart';

/// Browse jobs (website: /jobs). Public — anyone can browse and apply.
class JobsListPage extends StatelessWidget {
  const JobsListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(create: (_) => JobsListCubit()..load(), child: const _JobsListView());
  }
}

class _JobsListView extends StatefulWidget {
  const _JobsListView();

  @override
  State<_JobsListView> createState() => _JobsListViewState();
}

class _JobsListViewState extends State<_JobsListView> {
  final _keywords = TextEditingController();
  final _location = TextEditingController();
  final _scroll = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 500) {
        context.read<JobsListCubit>().loadMore();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _keywords.dispose();
    _location.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _debounced(void Function() run) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (mounted) run();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<JobsListCubit>();
    return Scaffold(
      appBar: AppBar(title: const Text('Find jobs')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _keywords,
                  textInputAction: TextInputAction.search,
                  onChanged: (v) => _debounced(() => cubit.search(v)),
                  onSubmitted: cubit.search,
                  decoration: const InputDecoration(
                    hintText: 'Job title, company or keyword',
                    prefixIcon: Icon(Icons.search),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _location,
                  textInputAction: TextInputAction.search,
                  onChanged: (v) => _debounced(() => cubit.setLocation(v)),
                  onSubmitted: cubit.setLocation,
                  decoration: const InputDecoration(
                    hintText: 'City or postcode',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                ),
              ],
            ),
          ),
          BlocBuilder<JobsListCubit, JobsListState>(
            buildWhen: (a, b) => a.filters.jobType != b.filters.jobType,
            builder: (context, state) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Row(
                children: [
                  for (final entry in [const MapEntry<String?, String>(null, 'All'), ...kJobTypes.entries])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(entry.value),
                        selected: state.filters.jobType == entry.key,
                        selectedColor: context.colors.primary,
                        labelStyle: TextStyle(
                          color: state.filters.jobType == entry.key ? Colors.white : context.colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => cubit.setJobType(entry.key),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: BlocBuilder<JobsListCubit, JobsListState>(builder: (context, state) => _body(context, state, cubit)),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, JobsListState state, JobsListCubit cubit) {
    if (state.loading && state.items.isEmpty) return const AppListSkeleton(height: 120);
    if (state.error != null && state.items.isEmpty) {
      return AppErrorView(message: state.error!, onRetry: cubit.load);
    }
    if (state.items.isEmpty) {
      return AppEmptyView(
        icon: Icons.work_off_outlined,
        title: 'No jobs match',
        message: 'Try another keyword or location.',
        action: state.filters.isEmpty
            ? null
            : OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(160, 44)),
                onPressed: () {
                  _keywords.clear();
                  _location.clear();
                  cubit.load(filters: const JobFilters());
                },
                child: const Text('Clear search'),
              ),
      );
    }
    return RefreshIndicator(
      onRefresh: cubit.load,
      child: ListView.separated(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: state.items.length + (state.hasMore ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          if (i >= state.items.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final job = state.items[i];
          return JobCard(
            job: job,
            onTap: () => context.push(RouteNames.jobDetailPath(job.id), extra: job),
          );
        },
      ),
    );
  }
}
