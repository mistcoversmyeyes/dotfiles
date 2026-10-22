def expect_prefix(prefix, source=None):
 wait('return require("cmp").visible()')
 deadline=time.monotonic()+8
 while True:
  items=entries()
  selected=[x for x in items if source is None or x['source']==source]
  if selected and all((x.get('filter') or x['label']).lower().startswith(prefix.lower()) for x in selected):return selected
  if time.monotonic()>deadline:raise AssertionError({'prefix':prefix,'source':source,'items':items})
  time.sleep(.1)
def choose(label,source='snippets'):
 wait('return require("cmp").visible()')
 for _ in range(120):
  selected=lua('local e=require("cmp").get_selected_entry();return e and {label=e.completion_item.label,source=e.source.name}')
  if selected and selected['label']==label and selected['source']==source:return
  keys('<C-n>')
 raise AssertionError(('not selectable',label,entries()))
def expand(ft,key):
 reset(ft);keys('for');expect_prefix('for');choose('for');keys(key)
 wait('return vim.snippet.active() and vim.api.nvim_buf_line_count(0)>1')
 return lua('return vim.api.nvim_buf_get_lines(0,0,-1,false)')
assert results[0]['value']=={'cmp':False,'blink':False}
keys(':tab')
wait('return package.loaded.cmp~=nil',3)
record('first_cmdline_without_insert',expect_prefix('tab','cmdline'))
keys('<Esc>')
reset();keys('ma')
items=expect_prefix('ma');assert {'main','match'}.issubset({x['label'] for x in items}),items
record('rust_snippets_prefix_ma',items)
keys('in');items=expect_prefix('main');assert any(x['label']=='main' for x in items)
record('rust_cached_list_narrows_to_main',items)
keys('<BS>');keys('<BS>');items=expect_prefix('ma');assert any(x['label']=='match' for x in items),items
record('rust_backspace_restores_candidates',items)
reset();keys('mian');time.sleep(.3)
wait('return not require("cmp").visible()');assert not entries();record('typo_not_matched')
reset();keys('MAIN');record('case_insensitive_prefix',expect_prefix('main'))
reset();keys('fn');expect_prefix('fn');choose('fn');keys('<Enter>')
wait('return vim.snippet.active() and vim.api.nvim_buf_line_count(0)>1')
assert lua('return vim.api.nvim_get_current_line():find("fn name",1,true)~=nil')
record('rust_function_template')
# Buffer candidates include deliberately misleading substring/typo matches.
reset('text');keys('<Esc>')
lua('vim.api.nvim_buf_set_lines(0,0,-1,false,{"mainBuffer macroBuffer mapBuffer remainBuffer amberBuffer",""});vim.api.nvim_win_set_cursor(0,{2,0});return true')
keys('i');keys('ma');items=expect_prefix('ma','buffer')
assert {'mainBuffer','macroBuffer','mapBuffer'}.issubset({x['label'] for x in items}),items
record('buffer_prefix_only',items)
# File and directory names, including a directory containing spaces.
for name in ('main.txt','map.txt','remain.txt'):(T/name).write_text('fixture\n')
(T/'space dir').mkdir(exist_ok=True)
for name in ('main.txt','map.txt','remain.txt'):(T/'space dir'/name).write_text('fixture\n')
reset('text');keys('./ma');items=expect_prefix('ma','path')
assert {'main.txt','map.txt'}.issubset({x['label'] for x in items}),items
record('path_prefix_only',items)
keys('in');record('path_prefix_narrows',expect_prefix('main','path'))
keys('<BS>');keys('<BS>');items=expect_prefix('ma','path');assert any(x['label']=='map.txt' for x in items)
record('path_backspace_restores',items)
reset('text');keys('"./space dir/ma');record('path_directory_with_spaces',expect_prefix('ma','path'))
# Selected snippets are accepted by either key, in all three D languages.
for ft in ('c','cpp','rust'):
 a=expand(ft,'<Tab>');b=expand(ft,'<Enter>');assert a==b,(a,b)
 record(ft+'_tab_enter_expand',a)
 lua('require("cmp").abort();return true');time.sleep(.15)
 before=lua('return vim.api.nvim_win_get_cursor(0)')
 keys('<Tab>');wait('return vim.api.nvim_win_get_cursor(0)[2]~='+str(before[1]))
 keys('<S-Tab>');wait('return vim.api.nvim_win_get_cursor(0)[2]=='+str(before[1]))
 record(ft+'_placeholder_navigation')
# Keep the user text even after manually selecting a preview in the menu.
expand('rust','<Enter>');keys('form');expect_prefix('form')
typed=lua('return vim.api.nvim_buf_get_lines(0,0,-1,false)')
choose('format');keys('<C-n>');choose('format')
keys('<Tab>');time.sleep(.25)
assert lua('return vim.api.nvim_buf_get_lines(0,0,-1,false)')==typed
assert lua('return vim.fn.mode()=="s"'),lua('return vim.fn.mode()')
record('tab_cancels_preview_and_advances',typed)
keys('form');expect_prefix('form');typed=lua('return vim.api.nvim_buf_get_lines(0,0,-1,false)');choose('format')
keys('<C-n>');choose('format');keys('<S-Tab>');time.sleep(.25)
assert lua('return vim.api.nvim_buf_get_lines(0,0,-1,false)')==typed
assert lua('return vim.fn.mode()=="s" and vim.api.nvim_win_get_cursor(0)[2]==4')
record('shift_tab_cancels_preview_and_returns',typed)
keys('form');expect_prefix('form');choose('format');keys('<Enter>')
wait('return vim.api.nvim_get_current_line():find("format!",1,true)~=nil')
record('enter_accepts_inside_placeholder')
reset('text');keys('<Tab>');assert lua('return vim.api.nvim_get_current_line()').isspace()
keys('<Enter>');wait('return vim.api.nvim_buf_line_count(0)==2');record('plain_tab_indent_enter_newline')
# Completion matching also applies to Ex commands, Ex paths, and search words.
keys('<Esc>');keys(':tab');items=expect_prefix('tab','cmdline');record('ex_command_prefix_only',items);keys('<Esc>')
keys(':edit ./ma');record('ex_path_prefix_only',expect_prefix('ma','path'));keys('<Esc>')
reset('text');keys('<Esc>')
lua('vim.api.nvim_buf_set_lines(0,0,-1,false,{"mainBuffer mapBuffer remainBuffer"});return true')
keys('/ma');record('search_prefix_only',expect_prefix('ma','buffer'));keys('<Esc>')
# Complete suggestions must not change native anchored forward/backward search.
lua('vim.api.nvim_buf_set_lines(0,0,-1,false,{"remain prefix","main match","map match"});vim.api.nvim_win_set_cursor(0,{1,0});return true')
keys('/^ma');keys('<Enter>')
wait('return vim.fn.mode()=="n" and vim.api.nvim_win_get_cursor(0)[1]==2')
assert lua('return vim.fn.getreg("/")=="^ma" and vim.v.searchforward==1')
record('native_forward_regex_search',lua('return {cursor=vim.api.nvim_win_get_cursor(0),pattern=vim.fn.getreg("/")}'))
lua('vim.api.nvim_win_set_cursor(0,{3,0});return true')
keys('?^ma');keys('<Enter>')
wait('return vim.fn.mode()=="n" and vim.api.nvim_win_get_cursor(0)[1]==2')
assert lua('return vim.fn.getreg("/")=="^ma" and vim.v.searchforward==0')
record('native_backward_regex_search',lua('return {cursor=vim.api.nvim_win_get_cursor(0),pattern=vim.fn.getreg("/")}'))
# Real clangd source, rather than buffer words that happen to look similar.
W=T/'cpp workspace';W.mkdir(exist_ok=True);(W/'.git').mkdir(exist_ok=True)
f=W/'prefix.cpp';f.write_text('int mainValue = 1;\nint mapValue = 2;\nint remainValue = 3;\nint run() { return ; }\n')
keys('<Esc>');lua('vim.cmd("edit! "..vim.fn.fnameescape('+json.dumps(str(f))+'));vim.api.nvim_win_set_cursor(0,{4,19});return true')
wait('return #vim.lsp.get_clients({bufnr=0,name="clangd"})==1 and vim.lsp.get_clients({bufnr=0,name="clangd"})[1].initialized',20)
keys('i');keys('ma');keys('<C-Space>')
items=expect_prefix('ma','nvim_lsp')
assert {'mainValue','mapValue'}.issubset({x['filter'] for x in items}),items
record('real_clangd_prefix_only',items)
record('only_nvim_cmp_loaded',lua('return {cmp=package.loaded.cmp~=nil,blink=package.loaded["blink.cmp"]~=nil}'))
assert results[-1]['value']=={'cmp':True,'blink':False}
print('PREFIX_COMPLETION_OK',len(results),flush=True)
