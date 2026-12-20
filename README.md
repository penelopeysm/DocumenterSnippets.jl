# DocumenterSnippets.jl

[![dev docs](https://img.shields.io/badge/docs-dev-blue.svg)](https://pysm.dev/DocumenterSnippets.jl) <a href="https://pysm.dev/DocumenterSnippets.jl">

DocumenterSnippets allows you to include code snippets from other files in your repository in your documentation.

This is useful for e.g. showing the implementation of a function, or including a worked example of code, without having to duplicate the contents in your documentation.

## Example usage

**For full details please see [the docs](https://pysm.dev/DocumenterSnippets.jl).**

### `docs/src/make.jl`

```julia
using DocumenterSnippets

# rest of your make.jl file
```

### `src/foo.jl`

```julia
# snippet: begin incr
function increment(x)
    return x + 1
end
# snippet: end incr
```

### `docs/src/index.md`

````
```@snippet
{root}/src/foo.jl incr
```
````

This should render in your docs as:

```julia
function increment(x)
    return x + 1
end
```
