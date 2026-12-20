using DocumenterSnippets
using Documenter
using Test

makedocs(;
    sitename = "DocumenterSnippets Test",
    remotes = nothing,
    plugins = [Snippets(; files = "files")],
    pages = ["index.md", "sub/page.md"],
)

# Extract the contents of all code blocks in an HTML file, as (language, code) pairs.
function code_blocks(html_file)
    s = read(html_file, String)
    return [
        (m[1], replace(m[2], "&quot;" => "\""))
            for m in eachmatch(r"<pre><code class=\"language-(\S+) hljs\">(.*?)</code></pre>"s, s)
    ]
end

const WHOLE = "function whole_file()\n    return \"whole\"\nend"

@testset "DocumenterSnippets.jl" begin
    @testset "successful build" begin
        blocks = code_blocks(joinpath(@__DIR__, "build", "index.html"))
        @test blocks == [
            # whole file, relative path
            ("julia", WHOLE),
            # whole file, {root}
            ("julia", WHOLE),
            # named directory
            ("julia", "top_level_value = 1"),
            # dedented region
            ("julia", "if true\n    indented_value = 2\nend"),
            # nested regions: markers for other snippets are left out
            ("julia", "outer_before = 3\ninner_value = 4\nouter_after = 5"),
            ("julia", "inner_value = 4"),
            # other language
            ("bash", "echo \"shell greeting\""),
            # inside an admonition
            ("julia", WHOLE),
        ]

        # relative paths are resolved from the Markdown file's own folder
        @test code_blocks(joinpath(@__DIR__, "build", "sub", "page", "index.html")) == [("julia", WHOLE)]
    end

    @testset "errors" begin
        # Build a one-page site containing `block` as an @snippet block, with `file.jl`
        # containing `contents`.
        function build(block; contents = "x = 1\n", lang = nothing)
            dir = mktempdir()
            mkpath(joinpath(dir, "docs", "src"))
            write(joinpath(dir, "file.jl"), contents)
            header = lang === nothing ? "```@snippet" : "```@snippet; lang = $lang"
            write(joinpath(dir, "docs", "src", "index.md"), "# Test\n\n$header\n$block\n```\n")
            return makedocs(;
                root = joinpath(dir, "docs"),
                sitename = "Test",
                remotes = nothing,
                doctest = false,
            )
        end

        @test_throws "is not a file" build("{root}/nonexistent.jl")
        @test_throws "is not a file" build("../nonexistent.jl")
        @test_throws "no named directory called `{nope}`" build("{nope}/file.jl")
        @test_throws "expected a path" build("")
        @test_throws "expected a path" build("{root}/file.jl a b")
        @test_throws "`lang` must be a string" build("{root}/file.jl"; lang = "1")

        @test_throws "no `snippet: begin s` marker" build("{root}/file.jl s")
        @test_throws "no `snippet: end s` marker" build(
            "{root}/file.jl s"; contents = "# snippet: begin s\nx = 1\n"
        )
        @test_throws "`snippet: end s` comes before `snippet: begin s`" build(
            "{root}/file.jl s"; contents = "# snippet: end s\n# snippet: begin s\n"
        )
        @test_throws "`snippet: begin s` appears more than once" build(
            "{root}/file.jl s"; contents = "# snippet: begin s\n# snippet: begin s\n# snippet: end s\n"
        )
        @test_throws "`snippet: end s` appears more than once" build(
            "{root}/file.jl s"; contents = "# snippet: begin s\n# snippet: end s\n# snippet: end s\n"
        )
    end
end
