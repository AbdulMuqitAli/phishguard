import 'package:flutter/material.dart';

import '../database/db_helper.dart';
import '../helpers/link_helpers.dart';
import '../routes/route_names.dart';
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';

class LinkHistoryScreen extends StatefulWidget {
  const LinkHistoryScreen({super.key});

  @override
  State<LinkHistoryScreen> createState() => _LinkHistoryScreenState();
}

class _LinkHistoryScreenState extends State<LinkHistoryScreen> {
  List<Map<String, dynamic>> allLinks = [];
  List<Map<String, dynamic>> filteredLinks = [];
  String searchQuery = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadLinks();
  }

  void loadLinks() async {
    final data = await DBHelper.getLinks();

    if (!mounted) return;

    setState(() {
      allLinks = data;
      filteredLinks = data;
      isLoading = false;
    });
  }

  void _filter(String query) {
    setState(() {
      searchQuery = query;
      if (query.isEmpty) {
        filteredLinks = allLinks;
      } else {
        filteredLinks = allLinks
            .where((l) => (l['url'] as String).toLowerCase().contains(query.toLowerCase()))
            .toList();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AppScaffold(
      title: 'Single Link History',
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Search Bar
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search URL history...',
                      prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () => _filter(''),
                            )
                          : null,
                    ),
                    onChanged: _filter,
                  ),
                ),

                // List or Empty
                Expanded(
                  child: filteredLinks.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.history_rounded,
                                size: 70,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                searchQuery.isNotEmpty ? 'No links matching "$searchQuery"' : 'No link history yet',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.add_link_rounded),
                                label: const Text('Analyze New Link'),
                                onPressed: () {
                                  Navigator.pushNamed(context, RouteNames.analyzeLink);
                                },
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: filteredLinks.length,
                          itemBuilder: (context, index) {
                            final link = filteredLinks[index];
                            final int score = link['score'] as int;
                            final Color color = scoreColor(score);

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () {
                                  Navigator.pushNamed(
                                    context,
                                    RouteNames.linkReport,
                                    arguments: link,
                                  );
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: color.withValues(alpha: 0.12),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(scoreIcon(score), color: color, size: 20),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  link['url'],
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 14,
                                                  ),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  link['date'] ?? '',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: color,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '$score/100',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Divider(height: 20),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          TextButton.icon(
                                            icon: const Icon(Icons.update_rounded, size: 16, color: AppColors.accentOrange),
                                            label: const Text('Add to Update', style: TextStyle(color: AppColors.accentOrange)),
                                            onPressed: () async {
                                              await DBHelper.addToUpdateByUrl(
                                                link['url'],
                                                score: link['score'] as int?,
                                                details: link['details'] as String?,
                                              );
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    content: const Text('Added link to scheduled updates queue!'),
                                                    action: SnackBarAction(
                                                      label: 'VIEW QUEUE',
                                                      textColor: AppColors.accentOrange,
                                                      onPressed: () => Navigator.pushNamed(context, RouteNames.update),
                                                    ),
                                                  ),
                                                );
                                              }
                                            },
                                          ),
                                          OutlinedButton.icon(
                                            icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                                            label: const Text('PDF'),
                                            onPressed: () {
                                              Navigator.pushNamed(
                                                context,
                                                RouteNames.pdfReport,
                                                arguments: link,
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
