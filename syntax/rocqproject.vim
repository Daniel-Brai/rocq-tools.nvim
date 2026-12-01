" Vim syntax file
" Language: _RocqProject and _CoqProject

if exists('b:current_syntax')
  finish
endif

syn match rocqprojectComment '#.*$'
syn match rocqprojectFlag '^\s*-\%(R\|Q\|I\|arg\|docroot\)\>'
syn match rocqprojectVar '^\s*\w\+\s*='

hi def link rocqprojectComment Comment
hi def link rocqprojectFlag Keyword
hi def link rocqprojectVar Identifier

let b:current_syntax = 'rocqproject'
