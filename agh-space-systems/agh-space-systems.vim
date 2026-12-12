" Vim color scheme
" Based on the AGH Space Systems color palette

set background=dark
hi clear
if exists("syntax_on")
  syntax reset
endif

let g:colors_name = "agh-space-systems"

hi Normal       ctermfg=15  ctermbg=234 guifg=#F9F9F9 guibg=#111F3C gui=NONE
hi Cursor       ctermfg=234 ctermbg=220 guifg=#111F3C guibg=#FFCE5C gui=NONE
hi CursorLine   ctermbg=235 guibg=#1A2A4D gui=NONE
hi CursorColumn ctermbg=235 guibg=#1A2A4D gui=NONE
hi LineNr       ctermfg=59  guifg=#657694 gui=NONE
hi CursorLineNr ctermfg=220 guifg=#FFCE5C gui=NONE
hi VertSplit    ctermfg=59  ctermbg=234 guifg=#657694 guibg=#111F3C gui=NONE
hi StatusLine   ctermfg=15  ctermbg=59  guifg=#F9F9F9 guibg=#657694 gui=NONE
hi StatusLineNC ctermfg=59  ctermbg=234 guifg=#657694 guibg=#111F3C gui=NONE
hi WildMenu     ctermfg=234 ctermbg=220 guifg=#111F3C guibg=#FFCE5C gui=NONE
hi Visual       ctermbg=59  guibg=#657694 gui=NONE
hi VisualNOS    ctermbg=59  guibg=#657694 gui=NONE
hi Search       ctermfg=234 ctermbg=220 guifg=#111F3C guibg=#FFCE5C gui=NONE
hi IncSearch    ctermfg=234 ctermbg=220 guifg=#111F3C guibg=#FFCE5C gui=NONE
hi MatchParen   ctermfg=220 ctermbg=59  guifg=#FFCE5C guibg=#657694 gui=bold
hi Pmenu        ctermfg=15  ctermbg=235 guifg=#F9F9F9 guibg=#0D1830 gui=NONE
hi PmenuSel     ctermfg=15  ctermbg=59  guifg=#F9F9F9 guibg=#657694 gui=NONE
hi PmenuSbar    ctermbg=59  guibg=#657694 gui=NONE
hi PmenuThumb   ctermbg=220 guibg=#FFCE5C gui=NONE
hi TabLine      ctermfg=59  ctermbg=234 guifg=#657694 guibg=#111F3C gui=NONE
hi TabLineSel   ctermfg=15  ctermbg=235 guifg=#F9F9F9 guibg=#1A2A4D gui=NONE
hi TabLineFill  ctermfg=234 ctermbg=234 guifg=#111F3C guibg=#111F3C gui=NONE
hi Folded       ctermfg=59  ctermbg=234 guifg=#657694 guibg=#111F3C gui=NONE
hi FoldColumn   ctermfg=59  ctermbg=234 guifg=#657694 guibg=#111F3C gui=NONE
hi NonText      ctermfg=59  guifg=#657694 gui=NONE
hi SpecialKey   ctermfg=59  guifg=#657694 gui=NONE
hi EndOfBuffer  ctermfg=59  guifg=#657694 gui=NONE
hi Directory    ctermfg=220 guifg=#DFAE24 gui=NONE
hi Title        ctermfg=220 guifg=#DFAE24 gui=bold
hi ErrorMsg     ctermfg=15  ctermbg=220 guifg=#F9F9F9 guibg=#DFAE24 gui=NONE
hi WarningMsg   ctermfg=220 guifg=#DFAE24 gui=NONE
hi MoreMsg      ctermfg=220 guifg=#DFAE24 gui=NONE
hi ModeMsg      ctermfg=220 guifg=#DFAE24 gui=NONE
hi Question     ctermfg=220 guifg=#DFAE24 gui=NONE
hi ColorColumn  ctermbg=235 guibg=#1A2A4D gui=NONE
hi SignColumn   ctermfg=59  ctermbg=234 guifg=#657694 guibg=#111F3C gui=NONE
hi DiffAdd      ctermbg=235 guibg=#1A2A4D gui=NONE
hi DiffChange   ctermbg=235 guibg=#1A2A4D gui=NONE
hi DiffDelete   ctermfg=59  ctermbg=234 guifg=#657694 guibg=#111F3C gui=NONE
hi DiffText     ctermbg=59  guibg=#657694 gui=NONE
hi SpellBad     cterm=underline ctermbg=235 gui=undercurl guisp=#DFAE24
hi SpellCap     cterm=underline ctermbg=235 gui=undercurl guisp=#FFCE5C
hi SpellRare    cterm=underline ctermbg=235 gui=undercurl guisp=#657694
hi SpellLocal   cterm=underline ctermbg=235 gui=undercurl guisp=#FFCE5C
hi Conceal      ctermfg=59  guifg=#657694 gui=NONE
hi QuickFixLine ctermfg=234 ctermbg=220 guifg=#111F3C guibg=#FFCE5C gui=NONE

" Syntax highlighting
hi Comment      ctermfg=59  guifg=#8D8F8F gui=italic
hi Constant     ctermfg=220 guifg=#FFCE5C gui=NONE
hi String       ctermfg=220 guifg=#FFCE5C gui=NONE
hi Character    ctermfg=220 guifg=#FFCE5C gui=NONE
hi Number       ctermfg=220 guifg=#FFCE5C gui=NONE
hi Boolean      ctermfg=220 guifg=#FFCE5C gui=NONE
hi Float        ctermfg=220 guifg=#FFCE5C gui=NONE
hi Identifier   ctermfg=15  guifg=#F9F9F9 gui=NONE
hi Function     ctermfg=59  guifg=#657694 gui=NONE
hi Statement    ctermfg=220 guifg=#DFAE24 gui=NONE
hi Conditional  ctermfg=220 guifg=#DFAE24 gui=NONE
hi Repeat       ctermfg=220 guifg=#DFAE24 gui=NONE
hi Label        ctermfg=220 guifg=#DFAE24 gui=NONE
hi Operator     ctermfg=220 guifg=#DFAE24 gui=NONE
hi Keyword      ctermfg=220 guifg=#DFAE24 gui=NONE
hi Exception    ctermfg=220 guifg=#DFAE24 gui=NONE
hi PreProc      ctermfg=59  guifg=#657694 gui=NONE
hi Include      ctermfg=59  guifg=#657694 gui=NONE
hi Define       ctermfg=220 guifg=#DFAE24 gui=NONE
hi Macro        ctermfg=220 guifg=#DFAE24 gui=NONE
hi PreCondit    ctermfg=220 guifg=#DFAE24 gui=NONE
hi Type         ctermfg=15  guifg=#F9F9F9 gui=NONE
hi StorageClass ctermfg=220 guifg=#DFAE24 gui=NONE
hi Structure    ctermfg=15  guifg=#F9F9F9 gui=NONE
hi Typedef      ctermfg=15  guifg=#F9F9F9 gui=NONE
hi Special      ctermfg=220 guifg=#FFCE5C gui=NONE
hi SpecialChar  ctermfg=220 guifg=#FFCE5C gui=NONE
hi Tag          ctermfg=220 guifg=#DFAE24 gui=NONE
hi Delimiter    ctermfg=59  guifg=#8D8F8F gui=NONE
hi SpecialComment ctermfg=59 guifg=#8D8F8F gui=italic
hi Debug        ctermfg=220 guifg=#DFAE24 gui=NONE
hi Underlined   cterm=underline ctermfg=15 guifg=#F9F9F9 gui=underline
hi Ignore       ctermfg=59  guifg=#8D8F8F gui=NONE
hi Error        ctermfg=15  ctermbg=220 guifg=#F9F9F9 guibg=#DFAE24 gui=NONE
hi Todo         ctermfg=234 ctermbg=220 guifg=#111F3C guibg=#FFCE5C gui=bold

" Tree-sitter / modern syntax groups
hi @comment               ctermfg=59  guifg=#8D8F8F gui=italic
hi @constant              ctermfg=220 guifg=#FFCE5C gui=NONE
hi @constant.builtin      ctermfg=220 guifg=#FFCE5C gui=NONE
hi @string                ctermfg=220 guifg=#FFCE5C gui=NONE
hi @string.escape         ctermfg=220 guifg=#DFAE24 gui=NONE
hi @character             ctermfg=220 guifg=#FFCE5C gui=NONE
hi @number                ctermfg=220 guifg=#FFCE5C gui=NONE
hi @boolean               ctermfg=220 guifg=#FFCE5C gui=NONE
hi @float                 ctermfg=220 guifg=#FFCE5C gui=NONE
hi @function              ctermfg=59  guifg=#657694 gui=NONE
hi @function.builtin      ctermfg=59  guifg=#657694 gui=NONE
hi @function.call         ctermfg=59  guifg=#657694 gui=NONE
hi @method                ctermfg=59  guifg=#657694 gui=NONE
hi @method.call           ctermfg=59  guifg=#657694 gui=NONE
hi @constructor           ctermfg=15  guifg=#F9F9F9 gui=NONE
hi @keyword               ctermfg=220 guifg=#DFAE24 gui=NONE
hi @keyword.function      ctermfg=220 guifg=#DFAE24 gui=NONE
hi @keyword.operator      ctermfg=220 guifg=#DFAE24 gui=NONE
hi @operator              ctermfg=220 guifg=#DFAE24 gui=NONE
hi @variable              ctermfg=15  guifg=#F9F9F9 gui=NONE
hi @variable.builtin      ctermfg=15  guifg=#F9F9F9 gui=NONE
hi @type                  ctermfg=15  guifg=#F9F9F9 gui=NONE
hi @type.builtin          ctermfg=15  guifg=#F9F9F9 gui=NONE
hi @type.definition       ctermfg=15  guifg=#F9F9F9 gui=NONE
hi @parameter             ctermfg=15  guifg=#F9F9F9 gui=NONE
hi @property              ctermfg=59  guifg=#657694 gui=NONE
hi @field                 ctermfg=59  guifg=#657694 gui=NONE
hi @tag                   ctermfg=220 guifg=#DFAE24 gui=NONE
hi @tag.attribute         ctermfg=59  guifg=#657694 gui=NONE
hi @tag.delimiter         ctermfg=59  guifg=#8D8F8F gui=NONE
hi @punctuation           ctermfg=59  guifg=#8D8F8F gui=NONE
hi @punctuation.bracket   ctermfg=220 guifg=#FFCE5C gui=NONE
hi @punctuation.delimiter ctermfg=59  guifg=#8D8F8F gui=NONE
hi @markup.heading        ctermfg=220 guifg=#DFAE24 gui=bold
hi @markup.bold           ctermfg=15  guifg=#F9F9F9 gui=bold
hi @markup.italic         ctermfg=15  guifg=#F9F9F9 gui=italic
hi @markup.link           ctermfg=59  guifg=#657694 gui=underline
hi @markup.link.url       ctermfg=220 guifg=#FFCE5C gui=underline
hi @markup.raw             ctermfg=220 guifg=#FFCE5C gui=NONE
hi @markup.list           ctermfg=220 guifg=#DFAE24 gui=NONE
hi @diff.plus             ctermfg=220 guifg=#FFCE5C gui=NONE
hi @diff.minus            ctermfg=220 guifg=#DFAE24 gui=NONE
hi @diff.delta            ctermfg=220 guifg=#DFAE24 gui=NONE
