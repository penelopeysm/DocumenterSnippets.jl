module DocumenterSnippets

using Documenter: Documenter, Selectors
using MarkdownAST: MarkdownAST

abstract type SnippetBlocks <: Documenter.Expanders.NestedExpanderPipeline end

Selectors.order(::Type{SnippetBlocks}) = 4.68 # number is arbitrary; it doesn't matter.
Selectors.matcher(::Type{SnippetBlocks}, node, _page, _doc) = Documenter.iscodelang(node, "@snippet")

const MARKER_REGEX = r"\bSNIPPET_(BEGIN|END)\s+(\S+)"

# We use a simple state machine to track whether we're before the snippet, inside the
# snippet, or after the snippet.
@enum SnippetState Before Inside After

# `snippet_name === nothing` means we want the entire file, so just filter out the markers
function select_lines(file_lines, _path, ::Nothing, _loc)
    return filter(line -> !occursin(MARKER_REGEX, line), file_lines)
end
function select_lines(file_lines, path, snippet_name::AbstractString, loc)
    selected = String[]
    state = Before

    for line in file_lines
        m = match(MARKER_REGEX, line)
        if m === nothing
            state == Inside && push!(selected, line)
        elseif m[2] == snippet_name
            if m[1] == "BEGIN"
                if state == Before
                    state = Inside
                else
                    error("@snippet at $loc: `SNIPPET_BEGIN $snippet_name` appears more than once in $path")
                end
            else
                if state == Inside
                    state = After
                elseif state == Before
                    error("@snippet at $loc: `SNIPPET_END $snippet_name` comes before `SNIPPET_BEGIN $snippet_name` in $path")
                elseif state == After
                    error("@snippet at $loc: `SNIPPET_END $snippet_name` appears more than once in $path")
                end
            end
        end
    end
    if state == Before
        error("@snippet at $loc: no `SNIPPET_BEGIN $snippet_name` marker in $path")
    elseif state == Inside
        error("@snippet at $loc: no `SNIPPET_END $snippet_name` marker in $path")
    end
    return selected
end

# Remove common indentation from lines.
function dedent(lines)
    isblank(line) = all(in((' ', '\t')), line)
    nonblank = [line for line in lines if !isblank(line)]
    isempty(nonblank) && return ["" for _ in lines]
    # Start by reading the first line's indentation, then go to the next line and shorten it
    # from the right (`chop` removes the last character) until it matches the next line's
    # indentation. Repeat until all lines have been checked. The result is the longest
    # common prefix. (This method is robust towards mixed tabs/spaces)
    prefix = match(r"^[ \t]*", first(nonblank)).match
    for line in nonblank
        while !startswith(line, prefix)
            prefix = chop(prefix)
        end
        # Can't trim anything else off, so we can terminate here
        isempty(prefix) && break
    end
    n = ncodeunits(prefix)
    return [isblank(line) ? "" : line[(n + 1):end] for line in lines]
end

function Selectors.runner(::Type{SnippetBlocks}, node::MarkdownAST.Node, page, doc)
    # Find the line number where the `@snippet` block is located in the Markdown file, for
    # error reporting. This is actually not perfect because `find_block_in_file` searches
    # for the `@snippet` block in the entire Markdown file, so if we have two `@snippet`
    # blocks with the same code, it will return the first one. However, it's the best we can
    # do since we don't have this information in any of the other objects.
    block_lines = Documenter.find_block_in_file(node.element.code, page.source)
    loc = Documenter.locrepr(doc, page, block_lines)

    # Parse the block settings and contents.
    success, _, settings = Documenter.parse_codeblock_args(
        "@snippet", node.element, doc, loc; allow_name = false, allowed_kwargs = [:lang]
    )
    success || return
    lang = get(settings, :lang, "julia")
    lang isa String || error("@snippet at $loc: `lang` must be a string, like `lang = \"bash\"`")
    args = split(strip(node.element.code))
    if !(1 <= length(args) <= 2)
        error("@snippet at $loc: expected `{path}` or `{path} {name}`, got `$(strip(node.element.code))`")
    end
    path = normpath(joinpath(dirname(page.source), args[1]))
    snippet_name = length(args) == 2 ? args[2] : nothing

    # Process the lines.
    if !isfile(path)
        error("@snippet at $loc: `$(args[1])` is not a file (looked for $(abspath(path)) -- paths are relative to the Markdown file)")
    end
    lines = dedent(select_lines(readlines(path), path, snippet_name, loc))
    node.element = MarkdownAST.CodeBlock(lang, join(lines, "\n"))
    return
end

end
