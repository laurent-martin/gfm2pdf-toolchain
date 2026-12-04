-- Language of the code blocks: a name that the syntax highlighters do not know (skylighting for LaTeX and HTML,
-- Typst) is replaced by the one they know. GitHub highlights `shell` as Bash.

local ALIASES = { shell = "bash" }

function CodeBlock(block)
    local language = ALIASES[block.classes[1]]
    if language == nil then return nil end
    block.classes[1] = language
    return block
end
