import 'dart:io';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:file_selector/file_selector.dart';

/// Runs a request of the platform and says in what way it has failed.
typedef Attempt = Future<Result<T>> Function<T>(Future<T> Function() action);

bool get _isDesktop =>
    Platform.isMacOS || Platform.isWindows || Platform.isLinux;

/// Answers the operations of [Files].
void registerFiles(PlatformServices services, Attempt attempt) {
  services.register(
    Files.choosing,
    (FileChoice choice) => _picked(attempt, () async {
      final List<XTypeGroup> kinds = kindsOf(choice.accept);
      final List<XFile> files = choice.several
          ? await openFiles(acceptedTypeGroups: kinds)
          : <XFile>[?await openFile(acceptedTypeGroups: kinds)];
      return <PageFile>[
        for (final XFile file in files)
          PageFile(
            file.name,
            await file.length(),
            file.openRead,
            mimeType: file.mimeType,
            handle: file,
          ),
      ];
    }),
  );
  if (!_isDesktop) {
    services.register(
      Files.saving,
      (SharedFile file) => services.call(Operation.save, file),
    );
    return;
  }
  services.register(
    Files.choosingFolder,
    (_) => _picked(attempt, () async {
      final String? path = await getDirectoryPath();
      return path == null ? <PageFile>[] : filesUnder(Directory(path));
    }),
  );
  services.register(Files.saving, (SharedFile file) async {
    final Result<FileSaveLocation?> place = await attempt(
      () => getSaveLocation(suggestedName: safeName(file.name)),
    );
    if (!place.ok) return Result<void>.problem(place.status, place.error);
    final String? path = place.value?.path;
    if (path == null) {
      return const Result<void>.problem(ServiceStatus.cancelled);
    }
    return attempt<void>(() async {
      final IOSink sink = File(path).openWrite();
      try {
        await sink.addStream(file.checkedRead());
        await sink.flush();
      } finally {
        await sink.close();
      }
    });
  });
}

Future<Result<List<PageFile>>> _picked(
  Attempt attempt,
  Future<List<PageFile>> Function() pick,
) async {
  final Result<List<PageFile>> files = await attempt(pick);
  return files.ok && files.value!.isEmpty
      ? const Result<List<PageFile>>.problem(ServiceStatus.cancelled)
      : files;
}

/// The endings in [accept]. The windows of the platforms have no name in
/// common for a kind such as `image/*`, so one of those shows every file.
List<XTypeGroup> kindsOf(List<String> accept) =>
    !_isDesktop || accept.isEmpty || accept.any((String kind) => kind[0] != '.')
    ? const <XTypeGroup>[]
    : <XTypeGroup>[
        XTypeGroup(
          extensions: <String>[
            for (final String kind in accept) kind.substring(1),
          ],
        ),
      ];

/// Every file in [folder] in the order of their names. A link is left out, as
/// it could lead back into the folder.
Future<List<PageFile>> filesUnder(Directory folder) async {
  final Uri root = folder.parent.uri;
  final List<PageFile> files = <PageFile>[];
  await for (final FileSystemEntity entity in folder.list(
    recursive: true,
    followLinks: false,
  )) {
    if (entity is! File) continue;
    final List<String> parts = entity.uri.pathSegments.sublist(
      root.pathSegments.where((String part) => part.isNotEmpty).length,
    );
    files.add(
      PageFile(
        parts.last,
        await entity.length(),
        entity.openRead,
        path: parts.join('/'),
        handle: XFile(entity.path),
      ),
    );
  }
  return files..sort((PageFile a, PageFile b) => a.path.compareTo(b.path));
}
