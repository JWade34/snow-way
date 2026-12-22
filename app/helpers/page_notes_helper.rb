module PageNotesHelper
  LINK = %r{\[([^\]]+)\]\((/[^)\s]*|https://[^)\s]+)\)}
  BOLD = /\*\*([^*]+)\*\*/

  # Escapes the note text, then turns [text](/path) into links and **text** into bold.
  def page_note_text(text)
    out = ERB::Util.html_escape(text).to_str
    out = out.gsub(LINK) do
      label, href = $1, CGI.unescapeHTML($2)
      external = href.start_with?("https://")
      tag.a(CGI.unescapeHTML(label), href: href, class: "text-cyan-300 underline underline-offset-2", **(external ? { target: "_blank", rel: "noopener" } : {}))
    end
    out.gsub(BOLD) { tag.strong(CGI.unescapeHTML($1)) }.html_safe
  end
end
