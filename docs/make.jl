using Documenter
using DocumenterSnippets

makedocs(
    sitename = "DocumenterSnippets",
    modules = [DocumenterSnippets],
    plugins = [Snippets(; examples="../examples")]
)
