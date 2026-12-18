syntax on               " enable syntax highlighting
set cursorline          " highlight the current line
set nobackup            " don't create pointless backup files; Use VCS instead
set autoread            " watch for file changes
set number              " show line numbers
set showcmd             " show selection metadata
set showmode            " show INSERT, VISUAL, etc. mode
set showmatch           " show matching brackets
set smarttab            " better backspace and tab functionality
set scrolloff=5         " show at least 5 lines above/below
filetype plugin indent on  " filetype detection, plugins and indent rules

" tabs and indenting
set expandtab           " spaces instead of tabs
set tabstop=2           " 2 spaces for tabs
set shiftwidth=2        " 2 spaces for indentation

" bells
set noerrorbells        " turn off audio bell
set visualbell          " but leave on a visual bell

" search
set hlsearch            " highlighted search results

" clipboard
set clipboard=unnamed   " allow yy, etc. to interact with OS X clipboard
