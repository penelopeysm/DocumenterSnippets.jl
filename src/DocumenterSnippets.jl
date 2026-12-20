module DocumenterSnippets

using Documenter: Documenter, Selectors
using MarkdownAST: MarkdownAST

export Snippets

"""
    Snippets(; root = "..", folders...)

Allows you to specify settings for `@snippet` blocks, by passing `plugins = [Snippets(...)]`
to `Documenter.makedocs`.

Keyword arguments allow you to specify *named directories* that `@snippet` paths can start
from. A named directory called `foo` allows you to write snippets like

````
```@snippet
{foo}/bar.jl
```
````

where the `{foo}` prefix is replaced with the path you specified for `foo`. This helps
reduce duplication of common paths and also makes it easier to reorganise files if
necessary.

Let's demonstrate this with an example project structure:

```
MyPackage.jl           <-- {root}
├── docs
│   ├── make.jl
│   ├── Project.toml
│   └── src
│       └── index.md
├── examples
│   └── demo.jl
├── Project.toml
└── src
    └── MyPackage.jl
```

By default, DocumenterSnippet always provides a `root` folder, which is the folder above the
docs folder. (This default is chosen to work with most Julia packages' layout.) You can
change this if you want to, e.g. if your project has a different structure.

On top of this, you may want to specify additional named directories. To do so, you can pass
extra keyword arguments to `Snippets`. For example, if you want to be able to refer to files
in the `examples` folder, you can do this:

```julia
makedocs(;
    # other args...
    plugins = [Snippets(examples = "../examples")]
)
```

Here, a relative path is always resolved with respect to Documenter's own root. For the vast
majority of users, this means the `docs` folder, or the one that contains `make.jl`. Thus,
`../examples` points to the `examples` folder in the project root.
"""
struct Snippets <: Documenter.Plugin
    folders::Dict{Symbol, String}
end
function Snippets(; root = "..", folders...)
    return Snippets(Dict{Symbol, String}(:root => root, (name => folder for (name, folder) in folders)...))
end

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
        error("@snippet at $loc: expected a path, optionally followed by a snippet name, got `$(strip(node.element.code))`")
    end
    snippet_name = length(args) == 2 ? args[2] : nothing

    # Paths starting with `{name}/` are relative to that folder, as set in `Snippets`; others
    # are relative to the Markdown file. (An absolute path stays absolute, because `joinpath`
    # ignores everything before an absolute part.)
    m = match(r"^\{(\w+)\}/(.*)$", args[1])
    if m !== nothing
        folders = Documenter.getplugin(doc, Snippets).folders
        name = Symbol(m[1])
        if !haskey(folders, name)
            available = join(("`{$n}`" for n in sort!(collect(keys(folders)))), ", ")
            error("@snippet at $loc: no folder `{$name}`; available: $available (add more with `Snippets($name = ...)`)")
        end
        folder = normpath(joinpath(doc.user.root, folders[name]))
        path = normpath(joinpath(folder, m[2]))
        hint = "`{$name}` is $folder"
    else
        path = normpath(joinpath(doc.user.root, dirname(page.source), args[1]))
        hint = "paths are relative to the Markdown file, unless they start with a `{name}/`"
    end

    # Process the lines.
    if !isfile(path)
        error("@snippet at $loc: `$(args[1])` is not a file (looked for $path; $hint)")
    end
    lines = dedent(select_lines(readlines(path), path, snippet_name, loc))
    node.element = MarkdownAST.CodeBlock(lang, join(lines, "\n"))
    return
end

end
