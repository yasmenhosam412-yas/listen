import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/api_consts.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/app_texts.dart';

class StudioAssistantChat extends StatefulWidget {
  final String initialTopic;
  final Function(String script) onApplyScript;

  const StudioAssistantChat({
    super.key,
    required this.initialTopic,
    required this.onApplyScript,
  });

  @override
  State<StudioAssistantChat> createState() => _StudioAssistantChatState();
}

class _StudioAssistantChatState extends State<StudioAssistantChat> {
  final List<Map<String, String>> _messages = [];
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _messages.add({
      "role": "ai",
      "text":
          "أهلاً بك في استوديو التخطيط! 🎙️\n\nلقد اخترت موضوع: '${widget.initialTopic}'. هل ترغب في أن نكتب سكريبت الحلقة كاملاً؟ أو ربما نناقش نقاطاً معينة لتعميق الفكرة؟",
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isLoading) return;

    setState(() {
      _messages.add({"role": "user", "text": text});
      _messageController.clear();
      _isLoading = true;
    });

    _scrollToBottom();

    try {
      final dio = Dio();

      final contents = _messages.map((msg) {
        return {
          "role": msg["role"] == "user" ? "user" : "model",
          "parts": [
            {"text": msg["text"]},
          ],
        };
      }).toList();

      final response = await dio.post(
        'https://generativelanguage.googleapis.com/v1/models/gemini-2.5-flash:generateContent?key=${ApiConsts.geminiApiKey}',
        data: {"contents": contents},
      );

      final reply =
          response.data['candidates']?[0]?['content']?['parts']?[0]?['text'];

      setState(() {
        _messages.add({
          "role": "ai",
          "text": reply ?? AppTexts.noResponseFromAi,
        });
      });
    } on DioException catch (e) {
      if (e.response?.statusCode == 429 ||
          e.message?.contains("429") == true ||
          e.response?.data.toString().contains("RATE_LIMIT_EXCEEDED") == true) {
        setState(() {
          _messages.add({"role": "ai", "text": AppTexts.rateLimitExceeded});
        });
      } else {
        setState(() {
          _messages.add({
            "role": "ai",
            "text": AppTexts.toastErrorWithMessage(e.message ?? ''),
          });
        });
      }
    } catch (e) {
      setState(() {
        _messages.add({
          "role": "ai",
          "text": AppTexts.toastErrorWithMessage(e.toString()),
        });
      });
    } finally {
      setState(() => _isLoading = false);
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xff1A1A1A) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[800] : Colors.grey[300],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primary2.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.forum, color: AppColors.primary2, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  AppTexts.studioPlanner.toUpperCase(),
                  style: (isDark ? AppTextStyles.font16White : AppTextStyles.font16Black).copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close, color: isDark ? Colors.white70 : Colors.black87),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Divider(color: isDark ? Colors.grey[800] : Colors.grey[200]),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  final isUser = msg["role"] == "user";
                  return Align(
                    alignment: isUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.all(16),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.75,
                      ),
                      decoration: BoxDecoration(
                        color: isUser 
                            ? AppColors.primary2 
                            : (isDark ? Colors.grey[900] : Colors.grey[100]),
                        borderRadius: BorderRadius.circular(20).copyWith(
                          bottomRight: isUser ? const Radius.circular(0) : null,
                          bottomLeft: !isUser ? const Radius.circular(0) : null,
                        ),
                        boxShadow: [
                          if (isUser)
                            BoxShadow(
                              color: AppColors.primary2.withValues(alpha: 0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            msg["text"]!,
                            style: TextStyle(
                              color: isUser 
                                  ? Colors.white 
                                  : (isDark ? Colors.white70 : Colors.black87),
                              height: 1.5,
                              fontSize: 14,
                            ),
                          ),
                          if (!isUser && index > 0 && msg["text"] != AppTexts.rateLimitExceeded) ...[
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () =>
                                  widget.onApplyScript(msg["text"]!),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isDark ? Colors.grey[800] : Colors.white,
                                foregroundColor: AppColors.primary2,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 4),
                                minimumSize: Size.zero,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  side: BorderSide(
                                      color: isDark ? Colors.grey[700]! : AppColors.primary2),
                                ),
                              ),
                              child: Text(
                                AppTexts.applyAsEpisodeScript.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? Colors.white : AppColors.primary2,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: LinearProgressIndicator(
                  backgroundColor: Colors.transparent,
                  color: AppColors.primary2,
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark ? Colors.grey[900] : Colors.grey[100],
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: TextField(
                      controller: _messageController,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black),
                      decoration: InputDecoration(
                        hintText: AppTexts.developEpisodeIdeaHint,
                        hintStyle: TextStyle(
                          color: isDark ? Colors.grey[600] : Colors.grey[500], 
                          fontSize: 14,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 14),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: _sendMessage,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: const BoxDecoration(
                      color: AppColors.primary2,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.send_rounded,
                        color: Colors.white, size: 20),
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
