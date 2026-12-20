using Documenter: Selectors, MarkdownAST

abstract type SnippetBlocks <: Documenter.Expanders.NestedExpanderPipeline end

Selectors.order(::Type{SnippetBlocks}) = 4.68 # The number is arbitrary; it doesn't matter.
Selectors.matcher(::Type{SnippetBlocks}, node, _page, _doc) = Documenter.iscode(node, "@snippet")

function Selectors.runner(::Type{SnippetBlocks}, node::MarkdownAST.Node, page, _doc)
    args = split(strip(node.element.code))
    path = joinpath(dirname(page.source), args[1])
    lines = readlines(path)
    if length(args) == 2
        name = args[2]
        first = findfirst(==("# BEGIN $name"), lines)
        last = findfirst(==("# END $name"), lines)
        if first === nothing || last === nothing
            error("@includecode: no `# BEGIN $name` / `# END $name` markers in $path")
        end
        lines = lines[(first + 1):(last - 1)]
    end
    node.element = MarkdownAST.CodeBlock("julia", join(lines, "\n"))
    return
end
