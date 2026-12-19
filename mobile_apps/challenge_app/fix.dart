import 'dart:io';
void main() {
  var f1 = File('lib/pages/home/livestreaming_pages/live_streaming_page.dart');
  var s1 = f1.readAsStringSync();
  s1 = s1.replaceAll('liveMessages.getAuthor!.getAvatar!.url!', 'liveMessages.getAuthor!.getAvatarUrl ?? \"\"');
  
  // Also fix the transparent text backgrounds
  s1 = s1.replaceAll('// colors: [Colors.black.withOpacity(0.5), Colors.black.withOpacity(0.02)],', 'color: Colors.black.withOpacity(0.5),');
  
  // Fix the sendGift crash
  s1 = s1.replaceAll('widget.mLiveStreamingModel!.setGifSenderImage =\n        widget.currentUser.getAvatar!;','if (widget.currentUser.getAvatar != null) widget.mLiveStreamingModel!.setGifSenderImage = widget.currentUser.getAvatar!;');
  
  // Fix the overlapping transparent box
  s1 = s1.replaceAll('if (isPrivateLive) {\n      if (liveStreamingModel.getAuthorId != widget.currentUser.objectId) {\n        openPayPrivateLiveSheet(liveStreamingModel);\n      }\n    }', 'if (isPrivateLive && !_privateLiveAlertShown) {\n      if (liveStreamingModel.getAuthorId != widget.currentUser.objectId) {\n        _privateLiveAlertShown = true;\n        WidgetsBinding.instance.addPostFrameCallback((_) {\n          openPayPrivateLiveSheet(liveStreamingModel);\n        });\n      }\n    }');
  
  f1.writeAsStringSync(s1);

  var f2 = File('lib/pages/home/audio_live_page/audio_live_page.dart');
  var s2 = f2.readAsStringSync();
  s2 = s2.replaceAll('liveMessages.getAuthor!.getAvatar!.url!', 'liveMessages.getAuthor!.getAvatarUrl ?? \"\"');
  
  // fix the background of text in audio live page
  s2 = s2.replaceAll('colors: [Colors.black.withOpacity(0.5), Colors.black.withOpacity(0.02)],', 'color: Colors.black.withOpacity(0.5),');
  
  f2.writeAsStringSync(s2);
}
