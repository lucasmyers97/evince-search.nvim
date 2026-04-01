# evince-search.nvim

A simple plugin to implement latex forward- and inverse-search on PDFs displayed with the Evince PDF reader.

## Requirements

Plugin requires Neovim >=0.11, and the `texlab` language server to be installed and enabled.
The plugin also assumes you're running a Linux distro with the `gdbus` command (although if you have Evince I assume you are).

## Usage

To forward search, put your cursor on the desired line and use the `:EvinceForward` command.
Evince should navigate to the corresponding point in the PDF, and put a red box around the relevant text.

To inverse search, make sure the .tex file is your current buffer and then `CTRL`-left click on Evince where you want to navigate to.
Note that the `.pdf` and `.tex` files need to have the same name (apart from the extension).

## Installation

Using [lazy.nvim](https://github.com/folke/lazy.nvim):
```lua
{ 'lucasmyers97/evince-search.nvim' }
```
