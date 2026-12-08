require "test_helper"

class MarkdownRendererTest < ActiveSupport::TestCase
  # resolver: title -> { href:, exists: } or nil(=未作成)
  def resolver
    ->(title) do
      if title == "存在ページ"
        { href: "/pages/exists", exists: true }
      else
        { href: "/pages/new?title=#{title}", exists: false }
      end
    end
  end

  def render(md) = MarkdownRenderer.new(link_resolver: resolver).render(md).html

  def render_full(md, ref_map = {})
    MarkdownRenderer.new(link_resolver: resolver, ref_resolver: ->(h) { ref_map[h] }).render(md)
  end

  test "renders markdown headings" do
    assert_includes render("# 見出し"), "<h1>"
  end

  test "preserves the commonmarker 2.x rendering defaults" do
    markdown = <<~MARKDOWN.chomp
      段落1行目
      段落2行目

      - [ ] 未完了
      - [x] 完了

      ~~打ち消し~~

      | A | B |
      | - | - |
      | 1 | 2 |

      https://example.com/path

      :smile:

      ```ruby
      puts :ok
      ```
    MARKDOWN

    expected = <<~HTML
      <p>段落1行目<br />
      段落2行目</p>
      <ul>
      <li><input type="checkbox" disabled="" /> 未完了</li>
      <li><input type="checkbox" checked="" disabled="" /> 完了</li>
      </ul>
      <p><del>打ち消し</del></p>
      <table>
      <thead>
      <tr>
      <th>A</th>
      <th>B</th>
      </tr>
      </thead>
      <tbody>
      <tr>
      <td>1</td>
      <td>2</td>
      </tr>
      </tbody>
      </table>
      <p><a href="https://example.com/path">https://example.com/path</a></p>
      <p>😄</p>
      <pre lang="ruby" style="background-color:#2b303b;"><code><span style="color:#96b5b4;">puts </span><span style="color:#a3be8c;">:ok
      </span></code></pre>
    HTML

    assert_equal expected, render(markdown)
  end

  test "existing wikilink becomes anchor with wikilink class" do
    html = render("[[存在ページ]]")
    assert_includes html, 'href="/pages/exists"'
    assert_includes html, 'class="wikilink"'
    assert_includes html, "存在ページ"
  end

  test "missing wikilink gets wikilink-new class" do
    html = render("[[新規]]")
    assert_includes html, "wikilink-new"
    assert_includes html, "title=新規"
  end

  test "sanitizes raw html / script" do
    html = render("<script>alert(1)</script>")
    assert_not_includes html, "<script>"
  end

  test "output html is html_safe" do
    assert_predicate render("ok"), :html_safe?
  end

  test "ref becomes numbered footnote and is collected" do
    mat = Object.new
    result = render_full("主張[[ref:abc12345]]", { "abc12345" => mat })
    assert_includes result.html, '<sup class="ref"><a href="#ref-1">[1]</a></sup>'
    assert_equal 1, result.references.size
    assert_equal mat, result.references.first.material
    assert_equal 1, result.references.first.number
    assert_equal "abc12345", result.references.first.handle
  end

  test "duplicate ref to same handle reuses number and single entry" do
    mat = Object.new
    result = render_full("a[[ref:h1]] b[[ref:h1]]", { "h1" => mat })
    assert_equal 2, result.html.scan('href="#ref-1"').size
    assert_equal 1, result.references.size
  end

  test "multiple materials numbered in appearance order" do
    m1 = Object.new
    m2 = Object.new
    result = render_full("x[[ref:h1]] y[[ref:h2]]", { "h1" => m1, "h2" => m2 })
    assert_equal [ 1, 2 ], result.references.map(&:number)
    assert_equal [ m1, m2 ], result.references.map(&:material)
  end

  test "broken ref shows red marker and is not collected" do
    result = render_full("x[[ref:missing1]]", {})
    assert_includes result.html, "ref-broken"
    assert_includes result.html, "壊れた出典"
    assert_empty result.references
  end

  test "ref syntax is not turned into a wikilink" do
    result = render_full("[[ref:abc12345]]", { "abc12345" => Object.new })
    assert_not_includes result.html, "wikilink"
  end

  test "no refs yields empty references" do
    result = render_full("ただの本文")
    assert_empty result.references
  end

  # ── セキュリティ回帰 ──

  # 壊れた出典マーカーに handle をそのまま出すため、handle 経由で実行可能 HTML にならないことを固定。
  test "broken ref handle cannot inject live HTML" do
    result = render_full("[[ref:<script>alert(1)</script>]]", {})
    assert_includes result.html, "ref-broken"
    assert_not_includes result.html, "<script>" # 生スクリプトにならない（Commonmarker＋html_escape の二重防御）
  end

  # build_anchor は href を生挿入するため、悪意あるタイトルでアンカーに余計な属性を注入できない
  # ことを統合で固定（Commonmarker の文字エスケープ＋実 resolver の URL エンコードの二重防御）。
  test "a malicious wikilink title cannot inject extra anchor attributes" do
    html = MarkdownRenderer.new(link_resolver: WikiLinkResolver.method(:call)).render('[[a" onmouseover="x]]').html
    anchor = Nokogiri::HTML.fragment(html).at_css("a")
    assert anchor, "アンカーが描画される"
    assert_equal %w[class href], anchor.attribute_nodes.map(&:name).sort # href と class のみ・注入なし
  end

  # commonmarker 2.9.0 の見出し自動アンカー（id + <a class="anchor">）を有効にすると、
  # aria-label / data-heading-content に見出しテキストが未置換のまま入り、後続の gsub が
  # その属性値の中の [[記事]] まで置換して HTML 構造を壊す。header_ids: nil で無効化してある。
  test "a wikilink inside a heading does not break the heading markup" do
    html = render("## [[ガンダム]]について")
    heading = Nokogiri::HTML.fragment(html).at_css("h2")

    assert heading, "見出しが描画される"
    assert_empty heading.attribute_nodes, "見出しに id やアンカー属性は付かない"
    assert_equal 1, heading.css("a").size, "リンクは wikilink の1本だけ"
    assert_equal "ガンダム", heading.at_css("a").text
  end

  test "renders nil and non-UTF-8 input without raising" do
    # nil.to_s は US-ASCII。Commonmarker は UTF-8 必須なので境界で変換される。
    assert_equal "", render(nil).strip
    assert_includes render("plain".encode(Encoding::US_ASCII)), "plain"
  end
end
