extends Node
# 伪本地化（pseudo-localization）运行时开关：给美术 / QA 一个「英文膨胀 1.4 倍」的界面检查模式
# 用法：godot --path . -- --pseudo
# 原理：用 Godot 4.8 引擎自带的 TranslationServer.pseudolocalize() 把当前语言包逐条重写，
# 再挂成一个临时语言包并切过去，所有 tr() 文本都会变成带重音 + 前后缀的膨胀文本。

const PSEUDO_LOCALE := "en_XA"


func _ready() -> void:
	if not OS.get_cmdline_user_args().has("--pseudo"):
		return
	if not install_pseudo_translation():
		push_warning("伪本地化安装失败：没有可用的翻译资源")
		return
	print("[pseudo] 伪本地化已启用（locale=%s），文本按 1.4 倍膨胀渲染" % PSEUDO_LOCALE)


# 把已加载语言包的每条 msgstr 伪本地化后合成一个临时语言包
func install_pseudo_translation() -> bool:
	var pseudo := Translation.new()
	pseudo.locale = PSEUDO_LOCALE
	var count := 0
	for locale in TranslationServer.get_loaded_locales():
		var source := TranslationServer.get_translation_object(locale)
		if source == null:
			continue
		for msgid in source.get_message_list():
			pseudo.add_message(msgid, TranslationServer.pseudolocalize(String(source.get_message(msgid))))
			count += 1
	if count == 0:
		return false
	TranslationServer.add_translation(pseudo)
	TranslationServer.set_locale(PSEUDO_LOCALE)
	return true
