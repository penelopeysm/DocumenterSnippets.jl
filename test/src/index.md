# Snippets

## Whole file, relative path

```@snippet
../files/whole.jl
```

## Whole file, `{root}`

```@snippet
{root}/test/files/whole.jl
```

## Named directory

```@snippet
{files}/regions.jl top_level
```

## Dedented region

```@snippet
{files}/regions.jl indented
```

## Nested regions

```@snippet
{files}/regions.jl outer
```

```@snippet
{files}/regions.jl inner
```

## Other language

```@snippet; lang = "bash"
{files}/script.sh greet
```

!!! note "Admonition"

    ```@snippet
    {files}/whole.jl
    ```
