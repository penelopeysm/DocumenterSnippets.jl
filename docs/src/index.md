# DocumenterSnippets.jl

DocumenterSnippets provides a Documenter plugin that includes code from other files in your project.

To enable it, just load it in your `make.jl` script with `using DocumenterSnippets`.
Additional customisation is available via the [`Snippets`](@ref) plugin (see [Named roots](@ref named-roots) below).

The general format of a snippet is

````markdown
```@snippet[; lang="language"]
file_name [snippet_name]
```
````

(DocumenterSnippets also Just Works with [DocumenterCodeBlocks.jl](https://github.com/fredrikekre/DocumenterCodeBlocks.jl).)

## Language

You can control the language in order to get syntax highlighting.
The default language is `julia` (of course!).
Other languages can be specified as strings.

## File names

Relative paths are always resolved with respect to the directory containing the Markdown file.
For example, here's the structure of the DocumenterSnippets repo:

```
DocumenterSnippets.jl
├── docs
│   ├── make.jl
│   └── src
│       └── index.md
├── examples
│   ├── complete_file.jl
│   └── snippet.jl
├── LICENSE.md
├── Project.toml
├── README.md
└── src
    └── DocumenterSnippets.jl
```

Since we are in `docs/src/index.md` now, to include `examples/complete_file.jl`, I would write:

````markdown
```@snippet
../../examples/complete_file.jl
```
````

which renders as

```@snippet
../../examples/complete_file.jl
```

### [Named roots](@id named-roots)

The `../../` can get pretty annoying.
DocumenterSnippets lets you define named roots, which are directories that can be referenced with `{name}/` instead of a relative path.

`{root}` is always available, and by default is the folder above `docs/` (i.e. the package root).
So, equally, we could have written:

````markdown
```@snippet
{root}/examples/complete_file.jl
```
````

You can also, if you want, define additional named roots by passing a [`Snippets`](@ref) object to `makedocs`:

```@snippet
../make.jl makedocs
```

That allows us to write:

````markdown
```@snippet
{examples}/complete_file.jl
```
````

and get the same thing:

```@snippet
{examples}/complete_file.jl
```

## Part of a file

To include only part of a file, we need to define *snippet regions*.
Snippet regions are delimited by special comments of the form `snippet: begin <name>` and `snippet: end <name>`, where `<name>` is the name of the snippet.

For example, this is what `examples/snippet.jl` looks like:

```@snippet
{examples}/snippet.jl
```

To only include the `hello_impl` snippet, we can write:

````markdown
```@snippet
{examples}/snippet.jl hello_impl
```
````

which renders as:

```@snippet
{examples}/snippet.jl hello_impl
```

Notice also that DocumenterSnippets will automatically dedent your code.

## The Snippets plugin

```@docs
Snippets
```
