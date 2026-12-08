class MarkdownRenderer
  Result = Struct.new(:html, :references, keyword_init: true)
  Reference = Struct.new(:number, :material, :handle, keyword_init: true)

  REF_PATTERN = /\[\[ref:([^\[\]]+?)\]\]/

  MARKDOWN = Commonmarker.new(
    options: {
      render: { hardbreaks: true, github_pre_lang: true, width: 80, escaped_char_spans: true },
      extension: {
        strikethrough: true, table: true, autolink: true, tasklist: true, shortcodes: true,
        header_ids: nil
      }
    },
    plugins: { syntax_highlighter: { theme: "base16-ocean.dark" } }
  )

  # 記事/About 本文用の標準構成を組んだレンダラを返す（resolver 配線の単一窓口）。
  # [[ref:slug]] は本文から一括解決（引用ごとの find_by N+1 を避ける）、[[title]] は WikiLinkResolver。
  def self.for_wiki(text)
    by_slug = Material.where(slug: RefExtractor.call(text)).index_by(&:slug)
    new(
      link_resolver: WikiLinkResolver.resolver_for(text),
      ref_resolver: ->(handle) { by_slug[handle] }
    )
  end

  # link_resolver: callable(title) -> { href:, exists: }
  # ref_resolver:  callable(handle) -> Material or nil
  def initialize(link_resolver:, ref_resolver: ->(_) { nil })
    @link_resolver = link_resolver
    @ref_resolver = ref_resolver
  end

  def render(markdown)
    # Commonmarker は UTF-8 以外を拒否する（nil.to_s は US-ASCII）。境界でそろえる。
    source = markdown.to_s
    source = source.encode(Encoding::UTF_8) unless source.encoding == Encoding::UTF_8
    # 1. GFM をレンダリング（既定で raw HTML はエスケープ = 安全）
    #
    # header_ids: nil で見出しの自動アンカーを無効化する。commonmarker 2.9.0 から
    # 見出しに id と <a class="anchor"> が付き、その aria-label / data-heading-content に
    # 見出しテキストが**そのまま**入るようになった。この段階では [[記事]] はまだ未置換なので、
    # 後続の gsub が属性値の中の [[記事]] まで <a href="..."> に置換してしまい、
    # 属性のクォートが閉じて HTML 構造が壊れる（例: `## [[ガンダム]]について`）。
    # アンカーを使いたくなったら、gsub による後処理をやめて HTML パーサでテキストノードだけを
    # 置換する形に作り直すこと。
    html = MARKDOWN.to_html(source)

    references = []
    numbers = {}
    # 2. 出典 [[ref:handle]] を先に消費（Wikiリンクと衝突させない）
    html = html.gsub(REF_PATTERN) { build_ref(Regexp.last_match(1).strip, references, numbers) }
    # 3. [[タイトル]] をアンカーに置換（renderer が生成する安全な HTML）
    html = html.gsub(WikiLinkExtractor::PATTERN) do
      title = Regexp.last_match(1).strip
      next Regexp.last_match(0) if title.empty?
      build_anchor(title)
    end

    Result.new(html: html.html_safe, references: references)
  end

  private

  def build_ref(handle, references, numbers)
    material = @ref_resolver.call(handle)
    unless material
      return %(<sup class="ref ref-broken">[壊れた出典: #{ERB::Util.html_escape(handle)}]</sup>)
    end
    number = numbers[handle] ||= begin
      n = references.size + 1
      references << Reference.new(number: n, material: material, handle: handle)
      n
    end
    %(<sup class="ref"><a href="#ref-#{number}">[#{number}]</a></sup>)
  end

  def build_anchor(title)
    info = @link_resolver.call(title) || { href: "#", exists: false }
    css = info[:exists] ? "wikilink" : "wikilink wikilink-new"
    %(<a href="#{info[:href]}" class="#{css}">#{ERB::Util.html_escape(title)}</a>)
  end
end
