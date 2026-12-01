"""Real terminal acceptance, including OMZ menu selection and ble.sh display."""
import importlib.util
import os
from pathlib import Path
import re
import shlex
import unittest

from test_git_worktree import Fixture, MODULE

HAS_PEXPECT = importlib.util.find_spec('pexpect') is not None
if HAS_PEXPECT:
    import pexpect

OMZ = Path(os.environ.get('CGW_TEST_OMZ', str(Path.home() / '.oh-my-zsh')))
BLE = Path(os.environ.get('CGW_TEST_BLE', str(Path.home() / '.config/bash/vendor/blesh/ble.sh')))


@unittest.skipUnless(HAS_PEXPECT, 'PTY acceptance requires existing pexpect')
class TerminalCompletion(Fixture):
    def session(self, shell='zsh', ble=False, startup=False):
        home = self.root / ('home-' + self._testMethodName)
        home.mkdir(exist_ok=True)
        for directory in ('.config', '.cache', '.local/share', '.run'):
            (home / directory).mkdir(parents=True, mode=0o700, exist_ok=True)
        env = dict(self.env, HOME=str(home), ZDOTDIR=str(home), TERM='xterm-256color',
                   XDG_CONFIG_HOME=str(home / '.config'), XDG_CACHE_HOME=str(home / '.cache'),
                   XDG_DATA_HOME=str(home / '.local/share'),
                   XDG_RUNTIME_DIR=str(home / '.run'),
                   PYTHONDONTWRITEBYTECODE='1', OMZ=str(OMZ), BLE=str(BLE))
        if shell == 'zsh':
            (home / '.zshrc').write_text('''
autoload -Uz compinit
compinit -d "$HOME/.zcompdump"
ZSH_CACHE_DIR="$HOME/cache"
source "$OMZ/lib/completion.zsh"
source "$OMZ/lib/key-bindings.zsh"
source "$MODULE/integration.sh" || exit 88
source "$MODULE/completion.zsh" || exit 89
source "$MODULE/completion.zsh" || exit 90
PROMPT='CGW-READY> '
''')
            args = ['-d', '-i']
        else:
            rc = home / 'bashrc'
            rc.write_text(('''
source "$BLE" --attach=none
bleopt complete_auto_complete=0
ble-import lib/core-complete
''' if ble else '') + '''
source "$MODULE/integration.sh" || exit 88
source "$MODULE/completion.bash" || exit 89
PS1='CGW-READY> '
''' + ('ble-attach\n' if ble else ''))
            if startup:
                (home / '.config/git-worktree').symlink_to(MODULE, target_is_directory=True)
                vendor = home / '.config/bash/vendor'
                vendor.mkdir(parents=True)
                (vendor / 'blesh').symlink_to(BLE.parent, target_is_directory=True)
                integrations = home / '.config/bash/integrations'
                integrations.mkdir()
                (integrations / 'fzf').symlink_to(MODULE.parent / 'bash/integrations/fzf', target_is_directory=True)
                rc.write_text('source "' + str(MODULE.parents[1] / 'dot_bashrc') + '"\n')
            args = ['--noprofile', '--rcfile', str(rc), '-i']
        child = pexpect.spawn(shell, args, cwd=self.main, env=env, encoding='utf-8', timeout=12, dimensions=(32, 180))
        artifacts = os.environ.get('CGW_TEST_ARTIFACTS')
        if artifacts:
            log = open(Path(artifacts) / (self._testMethodName + '.terminal.log'), 'w')
            child.logfile_read = log
            self.addCleanup(log.close)
        self.addCleanup(self.close_session, child)
        prompt = re.escape(str(self.main)) + r'\$ ' if startup else 'CGW-READY> '
        self.expect(child, prompt)
        if ble or startup:
            # ble-attach draws a prompt before its asynchronous keymap setup
            # finishes. A command round trip proves the editor is accepting
            # input; merely seeing that first prompt is not readiness.
            child.sendline('printf "__CGW_SESSION_READY__\\0"')
            self.expect(child, r'__CGW_SESSION_READY__\x00')
            self.expect(child, prompt)
        return child

    @staticmethod
    def expect(child, pattern):
        # Respond to cursor-position queries emitted by the existing line editor.
        while True:
            which = child.expect([pattern, '\x1b\\[6n'])
            if which == 0:
                return child.before + child.after
            child.send('\x1b[1;1R')

    @staticmethod
    def close_session(child):
        if child.isalive():
            child.sendcontrol('c')
            child.sendline('exit')
            try:
                child.expect(pexpect.EOF, timeout=3)
            except pexpect.TIMEOUT:
                child.terminate(force=True)
        child.close()

    def highlighted_row(self, child, previous=None, expected=None):
        pattern = r'\x1b\[(?:0;)?7m([^\r\n]*?)\x1b\[(?:0|27)m'
        while True:
            output = self.expect(child, pattern)
            row = re.findall(pattern, output)[-1]
            row = re.sub(r'\x1b\[[0-?]*[ -/]*[@-~]', '', row)
            # Repainting the current row is normal. Wait for the requested
            # change rather than mistaking an old redraw for cursor movement.
            if expected is not None:
                if row == expected:
                    return row
            elif previous is None or row != previous:
                return row

    def test_zsh_omz_cursor_menu_and_path_only_execution(self):
        if not (OMZ / 'lib/completion.zsh').exists():
            self.skipTest('local OMZ not available')
        child = self.session()
        child.sendline('cd "$ROOT"')
        self.expect(child, 'CGW-READY> ')
        child.send('git -C ' + str(self.root) + ' -C main worktree cd ' + str(self.root) + '/\t\t')
        display = self.expect(child, r'\[main\]')
        initial = self.highlighted_row(child)
        child.send('\x1b[B')  # Move the menu cursor down.
        down = self.highlighted_row(child, previous=initial)
        child.send('\t')
        forward = self.highlighted_row(child, previous=down)
        child.send('\x1b[Z')  # Shift-Tab back.
        backward = self.highlighted_row(child, expected=down)
        self.assertNotEqual(initial, down)
        self.assertNotEqual(down, forward)
        self.assertEqual(backward, down)
        child.sendline('')    # Accept selection, retaining the command line.
        child.sendline('')    # Execute the selected path.
        self.expect(child, 'CGW-READY> ')
        child.sendline('printf "__SELECTED__%s\\0" "$PWD"')
        selected = self.expect(child, r'__SELECTED__[^\x00]*\x00')
        actual = selected.rsplit('__SELECTED__', 1)[1].rstrip('\x00')
        self.assertIn(actual, [str(self.main), str(self.target), str(self.newline)])
        self.assertRegex(display, r'[0-9a-f]{9}')
        self.assertRegex(backward, r'[0-9a-f]{9} (?:\[|\(detached HEAD\))', 'menu selection must retain the commit description')

    def test_zsh_native_remove_and_move_keep_cursor_menus(self):
        if not (OMZ / 'lib/completion.zsh').exists():
            self.skipTest('local OMZ not available')
        for command in ('remove', 'move'):
            child = self.session()
            child.send('git worktree ' + command + ' ' + str(self.root) + '/\t\t')
            self.expect(child, r'\[main\]')
            initial = self.highlighted_row(child)
            child.send('\x1b[B')
            moved = self.highlighted_row(child, previous=initial)
            self.assertNotEqual(initial, moved)
            # Never execute a deletion/move: this is completion acceptance.
            child.terminate(force=True)
            child.close()

    def test_bash_readline_tab_executes_registered_path(self):
        child = self.session('bash')
        child.send('git -C ' + str(self.root) + ' -C main worktree c\t')
        child.send(' ' + str(self.root) + '/中文\t')
        child.sendline(' && printf "__NAV__%s\\0" "$PWD"')
        output = self.expect(child, r'__NAV__[^\x00]*\x00')
        actual = output.rsplit('__NAV__', 1)[1].rstrip('\x00')
        self.assertEqual(actual, str(self.target))

    def test_bash_ble_descriptions_and_path_only_execution(self):
        if not BLE.exists():
            self.skipTest('local pinned ble.sh not available')
        child = self.session('bash', ble=True)
        child.sendline('printf "__EDITOR__%s:%s:%s\\n" "${BLE_VERSION-}" "${BLE_ATTACHED-}" "${__CGW_BLE_INSTALLED-}"')
        editor = self.expect(child, r'__EDITOR__[0-9][^:\r\n]*:1:1')
        self.assertRegex(editor.rsplit('__EDITOR__', 1)[1], r'.+:1:1', 'ble.sh must actually attach and install the adapter')
        self.expect(child, 'CGW-READY> ')
        child.send('git worktree cd ' + str(self.root) + '/\t\t')
        display = self.expect(child, r'\[main\]')
        self.assertRegex(display, r'[0-9a-f]{9}')
        child.sendcontrol('c')
        child.sendline('printf "__SYNC__\\n"')
        self.expect(child, r'__SYNC__\r?\n')
        self.expect(child, 'CGW-READY> ')
        child.send('git worktree cd ' + str(self.root) + '/中文\t')
        # ble.sh completes asynchronously and deliberately cancels on new input.
        # Wait for the actual completed path before typing the next operator.
        self.expect(child, r'INJECTED')
        child.sendline(' && printf "__BLE_NAV__%s\\0" "$PWD"')
        output = self.expect(child, r'__BLE_NAV__[^\x00]*\x00')
        actual = output.rsplit('__BLE_NAV__', 1)[1].rstrip('\x00')
        self.assertEqual(actual, str(self.target))

    def test_ble_wrapper_does_not_evaluate_command_line_expressions(self):
        if not BLE.exists():
            self.skipTest('local pinned ble.sh not available')
        child = self.session('bash', ble=True)
        marker = self.root / 'evaluated-during-completion'
        payload = '$(touch ' + shlex.quote(str(marker)) + ')'
        # Suppress the separately owned native fallback to isolate the real
        # wrapper callback, still running against the actual ble.sh vendor.
        code = ('function __cgw_ble_fallback { return 0; }; '
                'comp_words=(git --version ' + shlex.quote(payload) + ' ""); '
                'comp_cword=3; COMPV=""; ble/cmdinfo/complete:git; '
                'printf "__SAFE_COMPLETION__\\0"')
        child.sendline(code)
        self.expect(child, r'__SAFE_COMPLETION__\x00')
        self.assertFalse(marker.exists(), 'completion must not execute the provided expression')

    def test_bash_wordbreak_characters_complete_without_duplicate_prefix(self):
        for name in ('colon:one', 'equals=one'):
            target = self.root / name
            self.git('-C', self.main, 'worktree', 'add', '--detach', target)
            try:
                prefix = str(target)[:-2]
                for argument in (prefix, "'" + prefix + "'", prefix.replace(':', '\\:').replace('=', '\\=')):
                    with self.subTest(argument=argument):
                        child = self.session('bash')
                        child.send('git worktree cd ' + argument + '\t')
                        child.sendline(' && printf "__WORDBREAK_NAV__%s\\0" "$PWD"')
                        output = self.expect(child, r'__WORDBREAK_NAV__[^\x00]*\x00')
                        actual = output.rsplit('__WORDBREAK_NAV__', 1)[1].rstrip('\x00')
                        self.assertEqual(actual, str(target))
                        self.close_session(child)
            finally:
                self.git('-C', self.main, 'worktree', 'remove', target)

    def test_bash_managed_startup_loads_navigation_before_ble_attach(self):
        if not BLE.exists():
            self.skipTest('local pinned ble.sh not available')
        child = self.session('bash', startup=True)
        child.send('git worktree cd ' + str(self.root) + '/中文\t')
        self.expect(child, r'INJECTED')
        child.sendline(' && printf "__STARTUP_NAV__%s\\0" "$PWD"')
        output = self.expect(child, r'__STARTUP_NAV__[^\x00]*\x00')
        actual = output.rsplit('__STARTUP_NAV__', 1)[1].rstrip('\x00')
        self.assertEqual(actual, str(self.target))

    def test_bash_managed_startup_completes_ordinary_git(self):
        if not BLE.exists():
            self.skipTest('local pinned ble.sh not available')
        child = self.session('bash', startup=True)
        child.send('git statu\t')
        self.expect(child, r'status')
        child.sendline(' --short && printf "__NATIVE_GIT_COMPLETED__\\0"')
        self.expect(child, r'__NATIVE_GIT_COMPLETED__\x00')

    def test_quoted_C_context_completion(self):
        context = self.main / 'quoted context'
        context.mkdir()
        for shell in ('bash', 'zsh'):
            with self.subTest(shell=shell):
                child = self.session(shell)
                child.send('git -C ' + shlex.quote(str(context)) + ' worktree cd ' + str(self.root) + '/中文\t')
                self.expect(child, r'INJECTED')
                child.sendline(' && printf "__QUOTED_CONTEXT__%s\\0" "$PWD"')
                output = self.expect(child, r'__QUOTED_CONTEXT__[^\x00]*\x00')
                actual = output.rsplit('__QUOTED_CONTEXT__', 1)[1].rstrip('\x00')
                self.assertEqual(actual, str(self.target))
                self.close_session(child)


if __name__ == '__main__':
    unittest.main()
