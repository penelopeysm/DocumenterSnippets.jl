using Documenter
using DocumenterSnippets

# snippet: begin makedocs
makedocs(
    sitename = "DocumenterSnippets",
    modules = [DocumenterSnippets],
    plugins = [Snippets(; examples="../examples")]
)
# snippet: end makedocs

deploydocs(; repo="github.com/penelopeysm/DocumenterSnippets.jl")
