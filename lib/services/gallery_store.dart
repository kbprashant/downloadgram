import 'package:photo_manager/photo_manager.dart';

/// Lists the media this app has saved, newest first.
class GalleryStore {
  /// The folder name used in DownloadsFolder.kt.
  static const _folder = 'Downloadgram';

  Future<List<AssetEntity>> load() async {
    // Android lets an app see the files it created without any permission, so
    // we never ask for access to the user's other photos.
    await PhotoManager.setIgnorePermissionCheck(true);
    final albums = await PhotoManager.getAssetPathList(hasAll: false);
    final media = [
      for (final album in albums)
        if (album.name == _folder)
          ...await album.getAssetListRange(
            start: 0,
            end: await album.assetCountAsync,
          ),
    ];
    return media..sort((a, b) => b.createDateTime.compareTo(a.createDateTime));
  }
}
