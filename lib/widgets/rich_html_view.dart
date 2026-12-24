import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sg_cms/core/core.dart';
import 'package:url_launcher/url_launcher.dart';

class RichHtmlView extends StatelessWidget {
  final String html;
  final TextStyle? textStyle;

  const RichHtmlView({
    super.key,
    required this.html,
    this.textStyle,
  });

  String? _extractYoutubeId(String? src) {
    if (src == null || src.isEmpty) return null;
    final match = RegExp(
      r'(?:youtube\.com|youtube-nocookie\.com)/(?:embed|watch\?v=|shorts/|v/)([A-Za-z0-9_-]{6,})|youtu\.be/([A-Za-z0-9_-]{6,})',
      caseSensitive: false,
    ).firstMatch(src);
    return match?.group(1) ?? match?.group(2);
  }

  Future<bool> _openUrl(String url) async {
    final resolved = UrlHelper.resolve(url) ?? url;
    final uri = Uri.tryParse(resolved);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return HtmlWidget(
      html,
      baseUrl: Uri.tryParse(UrlHelper.origin),
      onTapUrl: _openUrl,
      textStyle: textStyle ??
          GoogleFonts.almarai(
            fontSize: 14.5,
            height: 1.7,
            color: Theme.of(context).colorScheme.onSurface,
          ),
      customStylesBuilder: (element) {
        final classes = element.classes;
        final styles = <String, String>{};

        if (classes.contains('ql-align-center')) {
          styles['text-align'] = 'center';
        } else if (classes.contains('ql-align-right')) {
          styles['text-align'] = 'right';
        } else if (classes.contains('ql-align-left')) {
          styles['text-align'] = 'left';
        } else if (classes.contains('ql-align-justify')) {
          styles['text-align'] = 'justify';
        }

        if (classes.contains('ql-direction-rtl')) {
          styles['direction'] = 'rtl';
        }

        if (classes.contains('ql-size-small')) {
          styles['font-size'] = '0.85em';
        } else if (classes.contains('ql-size-large')) {
          styles['font-size'] = '1.35em';
        } else if (classes.contains('ql-size-huge')) {
          styles['font-size'] = '1.75em';
        }

        if (element.localName == 'img') {
          styles['max-width'] = '100%';
          styles['height'] = 'auto';
        }

        return styles.isEmpty ? null : styles;
      },
      customWidgetBuilder: (element) {
        if (element.localName == 'iframe') {
          final src = element.attributes['src'];
          final videoId = _extractYoutubeId(src);
          if (videoId != null) {
            return _YouTubeEmbedCard(videoId: videoId);
          }
        }
        return null;
      },
    );
  }
}

class _YouTubeEmbedCard extends StatelessWidget {
  final String videoId;
  const _YouTubeEmbedCard({required this.videoId});

  @override
  Widget build(BuildContext context) {
    final thumbUrl = 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
    final watchUrl = 'https://www.youtube.com/watch?v=$videoId';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: GestureDetector(
        onTap: () async {
          final uri = Uri.parse(watchUrl);
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CachedNetworkImage(
                  imageUrl: thumbUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => Container(
                    color: Colors.black87,
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
                  errorWidget: (_, _, _) => Container(
                    color: Colors.black87,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.smart_display_rounded,
                      color: Colors.white54,
                      size: 48,
                    ),
                  ),
                ),
                Container(
                  color: Colors.black.withValues(alpha: 0.22),
                ),
                Center(
                  child: Container(
                    width: 62,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF0000),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 32,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
