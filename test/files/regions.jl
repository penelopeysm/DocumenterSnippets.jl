# snippet: begin top_level
top_level_value = 1
# snippet: end top_level

function indented()
    # snippet: begin indented
    if true
        indented_value = 2
    end
    # snippet: end indented
end

# snippet: begin outer
outer_before = 3
# snippet: begin inner
inner_value = 4
# snippet: end inner
outer_after = 5
# snippet: end outer
