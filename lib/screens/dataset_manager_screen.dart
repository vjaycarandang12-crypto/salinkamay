import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class CsvFileModel {
  final File file;
  final String filename;
  final String label;
  final bool isClip;
  final DateTime modifiedTime;
  final int lineCount;

  CsvFileModel({
    required this.file,
    required this.filename,
    required this.label,
    required this.isClip,
    required this.modifiedTime,
    required this.lineCount,
  });
}

class LabelGroup {
  final String label;
  final List<CsvFileModel> files;

  LabelGroup({
    required this.label,
    required this.files,
  });

  int get totalFiles => files.length;
  int get staticCount => files.where((f) => !f.isClip).length;
  int get clipCount => files.where((f) => f.isClip).length;

  DateTime get newestModifiedTime {
    if (files.isEmpty) return DateTime.fromMillisecondsSinceEpoch(0);
    return files.map((f) => f.modifiedTime).reduce((a, b) => a.isAfter(b) ? a : b);
  }
}

enum SortOption {
  aToZ,
  zToA,
  mostFiles,
  fewestFiles,
  newest,
}

class DatasetManagerScreen extends StatefulWidget {
  const DatasetManagerScreen({super.key});

  @override
  State<DatasetManagerScreen> createState() => _DatasetManagerScreenState();
}

class _DatasetManagerScreenState extends State<DatasetManagerScreen> {
  bool _isLoading = true;
  List<LabelGroup> _allGroups = [];
  String _searchQuery = '';
  SortOption _sortOption = SortOption.aToZ;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  Future<void> _refreshData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final groups = await _loadDataset();
    if (mounted) {
      setState(() {
        _allGroups = groups;
        _isLoading = false;
      });
    }
  }

  Future<List<LabelGroup>> _loadDataset() async {
    try {
      final Directory? dir = await getExternalStorageDirectory();
      if (dir == null || !await dir.exists()) {
        return [];
      }

      final List<FileSystemEntity> entities = dir.listSync();
      final List<CsvFileModel> csvFiles = [];

      for (final entity in entities) {
        if (entity is File && p.extension(entity.path).toLowerCase() == '.csv') {
          final filename = p.basename(entity.path);
          final parsed = _parseFilename(filename);
          if (parsed == null) continue;

          final stat = await entity.stat();
          int lineCount = 0;
          try {
            final lines = await entity.readAsLines();
            lineCount = lines.where((l) => l.trim().isNotEmpty).length;
          } catch (_) {}

          csvFiles.add(CsvFileModel(
            file: entity,
            filename: filename,
            label: parsed.label,
            isClip: parsed.isClip,
            modifiedTime: stat.modified,
            lineCount: lineCount,
          ));
        }
      }

      final Map<String, List<CsvFileModel>> groupsMap = {};
      for (final fileModel in csvFiles) {
        groupsMap.putIfAbsent(fileModel.label, () => []).add(fileModel);
      }

      return groupsMap.entries.map((e) => LabelGroup(label: e.key, files: e.value)).toList();
    } catch (e) {
      debugPrint('Error loading dataset: $e');
      return [];
    }
  }

  _ParsedFilename? _parseFilename(String filename) {
    if (!filename.toLowerCase().endsWith('.csv')) return null;
    final name = filename.substring(0, filename.length - 4);

    if (name.contains('_clip_') || name.contains('_clip')) {
      final idx = name.contains('_clip_') ? name.indexOf('_clip_') : name.indexOf('_clip');
      final label = name.substring(0, idx);
      return _ParsedFilename(label.isEmpty ? 'UNLABELED' : label, true);
    } else {
      final match4 = RegExp(r'^(.*)_\d{8}_\d{6}_\d+$').firstMatch(name);
      if (match4 != null && match4.group(1)!.isNotEmpty) {
        return _ParsedFilename(match4.group(1)!, false);
      }

      final match3 = RegExp(r'^(.*)_\d{8}_\d{6}$').firstMatch(name);
      if (match3 != null && match3.group(1)!.isNotEmpty) {
        return _ParsedFilename(match3.group(1)!, false);
      }

      final parts = name.split('_');
      if (parts.length >= 3) {
        final label = parts.sublist(0, parts.length - 2).join('_');
        return _ParsedFilename(label.isEmpty ? 'UNLABELED' : label, false);
      } else {
        return _ParsedFilename(name.isEmpty ? 'UNLABELED' : name, false);
      }
    }
  }

  List<LabelGroup> get _filteredAndSortedGroups {
    var list = _allGroups.where((g) {
      if (_searchQuery.trim().isEmpty) return true;
      return g.label.toLowerCase().contains(_searchQuery.trim().toLowerCase());
    }).toList();

    switch (_sortOption) {
      case SortOption.aToZ:
        list.sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
        break;
      case SortOption.zToA:
        list.sort((a, b) => b.label.toLowerCase().compareTo(a.label.toLowerCase()));
        break;
      case SortOption.mostFiles:
        list.sort((a, b) => b.totalFiles.compareTo(a.totalFiles));
        break;
      case SortOption.fewestFiles:
        list.sort((a, b) => a.totalFiles.compareTo(b.totalFiles));
        break;
      case SortOption.newest:
        list.sort((a, b) => b.newestModifiedTime.compareTo(a.newestModifiedTime));
        break;
    }
    return list;
  }

  int get _totalCsvCount {
    return _allGroups.fold(0, (sum, g) => sum + g.totalFiles);
  }

  void _openLabelDetail(LabelGroup group) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LabelDetailScreen(
          group: group,
          onRefresh: _refreshData,
        ),
      ),
    );
    _refreshData();
  }

  Future<void> _deleteAllLabels() async {
    final files = _allGroups.expand((g) => g.files).toList();
    String typed = '';
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          scrollable: true,
          backgroundColor: const Color(0xFF1E1E1E),
          icon: const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 48),
          title: const Text('Delete ALL Labels?', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'CAUTION: This permanently deletes all ${_allGroups.length} labels and ${files.length} CSV files from this phone. This cannot be undone.\n\nType DELETE to continue.',
                style: const TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (val) => setDialogState(() => typed = val.trim()),
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'DELETE',
                  hintStyle: TextStyle(color: Colors.white24),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white30)),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.redAccent)),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.white12,
                disabledForegroundColor: Colors.white38,
              ),
              onPressed: typed == 'DELETE' ? () => Navigator.pop(ctx, true) : null,
              child: const Text('Delete All'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    setState(() => _isLoading = true);
    int failed = 0;
    for (final fileModel in files) {
      try {
        if (await fileModel.file.exists()) {
          await fileModel.file.delete();
        }
      } catch (e) {
        failed++;
        debugPrint('Error deleting file: $e');
      }
    }
    await _refreshData();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(failed == 0 ? 'All labels deleted' : '$failed files could not be deleted')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = _filteredAndSortedGroups;

    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Dataset Manager',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          PopupMenuButton<SortOption>(
            icon: const Icon(Icons.sort_rounded, color: Colors.white),
            color: const Color(0xFF1E1E1E),
            onSelected: (option) => setState(() => _sortOption = option),
            itemBuilder: (context) => const [
              PopupMenuItem(value: SortOption.aToZ, child: Text('A-Z', style: TextStyle(color: Colors.white))),
              PopupMenuItem(value: SortOption.zToA, child: Text('Z-A', style: TextStyle(color: Colors.white))),
              PopupMenuItem(value: SortOption.mostFiles, child: Text('Most Files', style: TextStyle(color: Colors.white))),
              PopupMenuItem(value: SortOption.fewestFiles, child: Text('Fewest Files', style: TextStyle(color: Colors.white))),
              PopupMenuItem(value: SortOption.newest, child: Text('Newest', style: TextStyle(color: Colors.white))),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.delete_forever_rounded),
            color: Colors.redAccent,
            disabledColor: Colors.white24,
            onPressed: _isLoading || _allGroups.isEmpty ? null : _deleteAllLabels,
            tooltip: 'Delete All Labels',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF2B6BFF)))
          : Column(
              children: [
                // Top Summary Card
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E1E),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2B6BFF).withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.folder_special_rounded, color: Color(0xFF2B6BFF), size: 28),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$_totalCsvCount CSV Files',
                            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_allGroups.length} total labels',
                            style: const TextStyle(color: Colors.white70, fontSize: 14),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Search Box
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    onChanged: (val) => setState(() => _searchQuery = val),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Search labels...',
                      hintStyle: const TextStyle(color: Colors.white38),
                      prefixIcon: const Icon(Icons.search, color: Colors.white54),
                      filled: true,
                      fillColor: const Color(0xFF1E1E1E),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Label Groups List
                Expanded(
                  child: groups.isEmpty
                      ? const Center(
                          child: Text(
                            'No dataset files found',
                            style: TextStyle(color: Colors.white54, fontSize: 16),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: groups.length,
                          itemBuilder: (context, index) {
                            final group = groups[index];
                            return Card(
                              color: const Color(0xFF1E1E1E),
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                title: Text(
                                  group.label,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    '${group.totalFiles} files (${group.staticCount} static, ${group.clipCount} clips)',
                                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                                  ),
                                ),
                                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white54),
                                onTap: () => _openLabelDetail(group),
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

class _ParsedFilename {
  final String label;
  final bool isClip;
  _ParsedFilename(this.label, this.isClip);
}

class LabelDetailScreen extends StatefulWidget {
  final LabelGroup group;
  final VoidCallback onRefresh;

  const LabelDetailScreen({
    super.key,
    required this.group,
    required this.onRefresh,
  });

  @override
  State<LabelDetailScreen> createState() => _LabelDetailScreenState();
}

class _LabelDetailScreenState extends State<LabelDetailScreen> {
  late String _currentLabel;
  late List<CsvFileModel> _files;

  @override
  void initState() {
    super.initState();
    _currentLabel = widget.group.label;
    _files = List.from(widget.group.files);
  }

  int get _staticCount => _files.where((f) => !f.isClip).length;
  int get _clipCount => _files.where((f) => f.isClip).length;

  Future<void> _deleteSingleFile(CsvFileModel fileModel) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Delete File', style: TextStyle(color: Colors.white)),
        content: Text('Delete file "${fileModel.filename}"?', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        if (await fileModel.file.exists()) {
          await fileModel.file.delete();
        }
      } catch (e) {
        debugPrint('Error deleting file: $e');
      }
      setState(() {
        _files.removeWhere((f) => f.filename == fileModel.filename);
      });
      widget.onRefresh();
      if (_files.isEmpty && mounted) {
        Navigator.pop(context);
      }
    }
  }

  Future<void> _deleteWholeLabel() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Delete Label', style: TextStyle(color: Colors.white)),
        content: Text('Delete label "$_currentLabel" and all ${_files.length} files?', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete All', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      for (final fileModel in _files) {
        try {
          if (await fileModel.file.exists()) {
            await fileModel.file.delete();
          }
        } catch (e) {
          debugPrint('Error deleting file: $e');
        }
      }
      widget.onRefresh();
      if (mounted) Navigator.pop(context);
    }
  }

  Future<void> _renameLabel() async {
    final controller = TextEditingController(text: _currentLabel);
    final String? newLabel = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E1E),
        title: const Text('Rename Label', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'New Label Name',
            labelStyle: TextStyle(color: Color(0xFF2B6BFF)),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white30)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF2B6BFF))),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2B6BFF)),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Rename', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (newLabel != null && newLabel.isNotEmpty && newLabel != _currentLabel) {
      final Directory? dir = await getExternalStorageDirectory();
      if (dir != null) {
        final List<CsvFileModel> updatedFiles = [];
        final String oldPrefix = '${_currentLabel}_';
        final String newPrefix = '${newLabel}_';
        final bool isCaseOnlyChange = _currentLabel.toLowerCase() == newLabel.toLowerCase();

        for (final fileModel in _files) {
          final oldFilename = fileModel.filename;
          if (oldFilename.startsWith(oldPrefix)) {
            final suffix = oldFilename.substring(oldPrefix.length);
            final newFilename = '$newPrefix$suffix';
            final newPath = p.join(dir.path, newFilename);
            final targetFile = File(newPath);

            try {
              if (isCaseOnlyChange) {
                if (await fileModel.file.exists()) {
                  final tempPath = '$newPath.tmp';
                  final tempFile = await fileModel.file.rename(tempPath);
                  final renamedFile = await tempFile.rename(newPath);
                  updatedFiles.add(CsvFileModel(
                    file: renamedFile,
                    filename: newFilename,
                    label: newLabel,
                    isClip: fileModel.isClip,
                    modifiedTime: fileModel.modifiedTime,
                    lineCount: fileModel.lineCount,
                  ));
                } else {
                  updatedFiles.add(fileModel);
                }
              } else {
                if (await targetFile.exists()) {
                  // If the new name already exists, skip that file and don't overwrite.
                  updatedFiles.add(fileModel);
                } else if (await fileModel.file.exists()) {
                  final renamedFile = await fileModel.file.rename(newPath);
                  updatedFiles.add(CsvFileModel(
                    file: renamedFile,
                    filename: newFilename,
                    label: newLabel,
                    isClip: fileModel.isClip,
                    modifiedTime: fileModel.modifiedTime,
                    lineCount: fileModel.lineCount,
                  ));
                } else {
                  updatedFiles.add(fileModel);
                }
              }
            } catch (e) {
              debugPrint('Error renaming file: $e');
              updatedFiles.add(fileModel);
            }
          } else {
            updatedFiles.add(fileModel);
          }
        }
        setState(() {
          _currentLabel = newLabel;
          _files = updatedFiles;
        });
      }
      widget.onRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _currentLabel,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded, color: Color(0xFF2B6BFF)),
            onPressed: _renameLabel,
            tooltip: 'Rename Label',
          ),
          IconButton(
            icon: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
            onPressed: _deleteWholeLabel,
            tooltip: 'Delete Label',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: const Color(0xFF1A1A1A),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${_files.length} Total Files',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  '$_staticCount static | $_clipCount clips',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _files.length,
              itemBuilder: (context, index) {
                final fileModel = _files[index];
                final formattedDate =
                    '${fileModel.modifiedTime.year}-${fileModel.modifiedTime.month.toString().padLeft(2, '0')}-${fileModel.modifiedTime.day.toString().padLeft(2, '0')} ${fileModel.modifiedTime.hour.toString().padLeft(2, '0')}:${fileModel.modifiedTime.minute.toString().padLeft(2, '0')}';

                return Card(
                  color: const Color(0xFF1E1E1E),
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    leading: Icon(
                      fileModel.isClip ? Icons.videocam_rounded : Icons.description_rounded,
                      color: fileModel.isClip ? const Color(0xFF2B6BFF) : Colors.amber,
                    ),
                    title: Text(
                      fileModel.filename,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '${fileModel.lineCount} frames  •  $formattedDate',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                      onPressed: () => _deleteSingleFile(fileModel),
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
