import 'package:photo_manager/photo_manager.dart';

/// Lists the media in Download/Downloadgram, newest first.
///
/// Android always lets an app see the files it created itself. After a
/// reinstall it counts as a new app, so older files need [requestAccess].
class GalleryStore {
  /// The folder name used in DownloadsFolder.kt.
  static const _folder = 'Downloadgram';

  static const _permission = PermissionRequestOption(
    androidPermission: AndroidPermission(
      type: RequestType.common,
      mediaLocation: false,
    ),
  );

  Future<bool> hasFullAccess() async {
    final state = await PhotoManager.getPermissionState(
      requestOption: _permission,
    );
    return state.isAuth;
  }

  Future<bool> requestAccess() async {
    final state = await PhotoManager.requestPermissionExtend(
      requestOption: _permission,
    );
    return state.isAuth;
  }

  Future<void> openSettings() => PhotoManager.openSetting();

  Future<List<AssetEntity>> load() async {
    // Without this, the plugin expects the permission that we leave optional.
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
