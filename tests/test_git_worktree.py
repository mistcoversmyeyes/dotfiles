"""Behavior checks against real Git and isolated Bash/Zsh processes."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

REPO = Path(__file__).resolve().parents[1]
MODULE = REPO / 'dot_config/git-worktree'


class Fixture(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp = tempfile.TemporaryDirectory(prefix='test-worktree-cd-')
        cls.root = Path(cls.temp.name)
        cls.main = cls.root / 'main'
        cls.target = cls.root / '中文 space\'$(touch INJECTED)'
        cls.newline = cls.root / 'line\nbreak'
        cls.env = {k: v for k, v in os.environ.items() if not k.startswith('GIT_')}
        cls.env.update(HOME=str(cls.root), ZDOTDIR=str(cls.root), GIT_CONFIG_GLOBAL='/dev/null',
                       GIT_CONFIG_NOSYSTEM='1', MODULE=str(MODULE), MAIN=str(cls.main),
                       TARGET=str(cls.target), NEWLINE=str(cls.newline), ROOT=str(cls.root))
        cls.git('init', '-b', 'main', cls.main)
        cls.git('-C', cls.main, '-c', 'user.name=Test', '-c', 'user.email=test@example.invalid',
                'commit', '--allow-empty', '-m', 'fixture')
        cls.git('-C', cls.main, 'worktree', 'add', '-b', 'feature', cls.target)
        cls.git('-C', cls.main, 'worktree', 'add', '--detach', cls.newline)
        (cls.main / 'subdir').mkdir()
        (cls.main / 'plain-file').write_text('not a directory')
        (cls.root / 'link').symlink_to(cls.target, target_is_directory=True)

    @classmethod
    def tearDownClass(cls):
        cls.temp.cleanup()

    @classmethod
    def git(cls, *args):
        return subprocess.run(['git', *map(str, args)], env=cls.env, capture_output=True, check=True)

    def run_shell(self, shell, code, before='', extra=None, cwd=None):
        env = dict(self.env, **(extra or {}))
        args = [shell, '--noprofile', '--norc'] if shell == 'bash' else [shell, '-f']
        return subprocess.run(args + ['-c', before + '\nsource "$MODULE/integration.sh" || exit 88\n' + code],
                              cwd=cwd or self.main, env=env, capture_output=True, text=True, timeout=10)


class Navigation(Fixture):
    def test_navigation_is_synchronous_and_cd_minus_returns(self):
        for shell in ('bash', 'zsh'):
            with self.subTest(shell=shell):
                p = self.run_shell(shell, 'git worktree cd "$TARGET" && printf "%s\\0" "$PWD"; cd - >/dev/null; printf "%s" "$PWD"')
                self.assertEqual(p.returncode, 0, p.stderr)
                self.assertEqual(p.stdout, str(self.target) + '\0' + str(self.main))
                self.assertFalse((self.main / 'INJECTED').exists())

    def test_usage_and_help(self):
        for shell in ('bash', 'zsh'):
            for tail, expected in [('', 2), ('--help', 0), ('-h', 0), ('"$TARGET" extra', 2)]:
                with self.subTest(shell=shell, tail=tail):
                    p = self.run_shell(shell, 'git worktree cd ' + tail)
                    self.assertEqual(p.returncode, expected, p.stderr)
                    self.assertIn('usage:', p.stdout + p.stderr)

    def test_invalid_targets_preserve_cwd_and_oldpwd(self):
        for shell in ('bash', 'zsh'):
            for target in ('"$MAIN/subdir"', '"$ROOT"', '"$ROOT/missing"', 'feature', "''", './absent/..', './plain-file/..'):
                with self.subTest(shell=shell, target=target):
                    p = self.run_shell(shell, 'OLDPWD=sentinel; git worktree cd ' + target +
                                       ' && exit 99; printf "%s\\0%s" "$PWD" "$OLDPWD"')
                    self.assertEqual(p.returncode, 0, p.stderr)
                    self.assertEqual(p.stdout, str(self.main) + '\0sentinel')

    def test_relative_context_symlink_and_newline(self):
        for shell in ('bash', 'zsh'):
            cases = [('git -C "$ROOT" -C main worktree cd ../link', self.target),
                     ('git -C "" worktree cd ../link', self.target),
                     ('git worktree cd "$MAIN/subdir/.."', self.main),
                     ('git -P -c probe.value=worktree worktree cd "$NEWLINE"', self.newline)]
            for command, expected in cases:
                with self.subTest(shell=shell, command=command):
                    p = self.run_shell(shell, command + ' && printf "%s" "$PWD"')
                    self.assertEqual(p.returncode, 0, p.stderr)
                    self.assertEqual(p.stdout, str(expected))

    def test_disappeared_registered_directory_fails(self):
        missing = self.root / ('gone-' + self.id().split('.')[-1])
        self.git('-C', self.main, 'worktree', 'add', '--detach', missing)
        shutil.rmtree(missing)
        for shell in ('bash', 'zsh'):
            p = self.run_shell(shell, 'git worktree cd "$GONE"', extra={'GONE': str(missing)})
            self.assertNotEqual(p.returncode, 0)

    def test_native_commands_and_bypass(self):
        for shell in ('bash', 'zsh'):
            for command in ['git --version', 'git -c "probe.value=a b $()" config --get probe.value',
                            'git --git-dir="$MAIN/.git" rev-parse --git-dir', 'git -C', 'git -C. status']:
                native = command.replace('git ', 'command git ', 1)
                wrapped = self.run_shell(shell, command)
                args = [shell, '--noprofile', '--norc'] if shell == 'bash' else [shell, '-f']
                direct = subprocess.run(args + ['-c', native], cwd=self.main, env=self.env,
                                        capture_output=True, text=True)
                self.assertEqual((wrapped.returncode, wrapped.stdout, wrapped.stderr),
                                 (direct.returncode, direct.stdout, direct.stderr), (shell, command))
            for prefix in ('command git', 'env git', shutil.which('git')):
                p = self.run_shell(shell, prefix + ' worktree cd "$TARGET"')
                self.assertEqual(p.returncode, 129, p.stderr)

    def test_git_alias_and_background_keep_native_semantics(self):
        for shell in ('bash', 'zsh'):
            p = self.run_shell(shell, 'git -c alias.probe="rev-parse --show-toplevel" probe; '
                               'git worktree cd "$TARGET" & wait; printf "%s" "$PWD"')
            self.assertEqual(p.returncode, 0, p.stderr)
            self.assertEqual(p.stdout, str(self.main) + '\n' + str(self.main))

    def test_repeat_source_and_no_python_for_ordinary_git(self):
        fake = self.root / 'fake-bin'
        fake.mkdir(exist_ok=True)
        executable = fake / 'python3'
        executable.write_text('#!/bin/sh\necho forbidden-python >&2\nexit 71\n')
        executable.chmod(0o755)
        for shell in ('bash', 'zsh'):
            p = self.run_shell(shell, 'source "$MODULE/integration.sh" || exit 89; git --version',
                               extra={'PATH': str(fake) + os.pathsep + self.env['PATH']})
            self.assertEqual(p.returncode, 0, p.stderr)
            self.assertNotIn('forbidden-python', p.stderr)
            p = self.run_shell(shell, 'git worktree cd "$TARGET"',
                               extra={'PATH': str(fake) + os.pathsep + self.env['PATH']})
            self.assertNotEqual(p.returncode, 0)

    def test_existing_git_alias_or_function_is_not_overwritten(self):
        for shell in ('bash', 'zsh'):
            for definition in ('function git { printf preserved; }', 'alias git="printf preserved"'):
                args = [shell, '--noprofile', '--norc'] if shell == 'bash' else [shell, '-f']
                code = 'if [ -n "${BASH_VERSION-}" ]; then shopt -s expand_aliases; fi\n' + definition + '\nsource "$MODULE/integration.sh"; eval git'
                p = subprocess.run(args + ['-c', code], cwd=self.main, env=self.env, capture_output=True, text=True)
                self.assertEqual(p.stdout, 'preserved', p.stderr)
                self.assertIn('conflict', p.stderr)

    def test_final_cd_permission_failure_preserves_state(self):
        if os.geteuid() == 0:
            self.skipTest('root bypasses directory permissions')
        locked = self.root / 'locked'
        self.git('-C', self.main, 'worktree', 'add', '--detach', locked)
        locked.chmod(0)
        try:
            for shell in ('bash', 'zsh'):
                p = self.run_shell(shell, 'OLDPWD=sentinel; git worktree cd "$LOCKED" && exit 99; '
                                   'printf "%s\\0%s" "$PWD" "$OLDPWD"', extra={'LOCKED': str(locked)})
                self.assertEqual(p.returncode, 0, p.stderr)
                self.assertEqual(p.stdout, str(self.main) + '\0sentinel')
        finally:
            locked.chmod(0o755)

    def test_missing_helper_does_not_break_git(self):
        empty = self.root / 'module-without-helper'
        empty.mkdir()
        shutil.copyfile(MODULE / 'integration.sh', empty / 'integration.sh')
        for shell in ('bash', 'zsh'):
            p = self.run_shell(shell, 'git --version', extra={'MODULE': str(empty)})
            self.assertEqual(p.returncode, 0, p.stderr)
            p = self.run_shell(shell, 'git worktree cd "$TARGET"', extra={'MODULE': str(empty)})
            self.assertNotEqual(p.returncode, 0)
            self.assertIn('unavailable', p.stderr)


class Completion(Fixture):
    def test_late_frontend_can_wrap_us_without_becoming_our_backend(self):
        p = self.run_shell('bash', '''
source "$MODULE/completion.bash" || exit 90
late_frontend() { __cgw_complete_bash "$@"; }
complete -F late_frontend git
before=$(complete -p git)
source "$MODULE/completion.bash" || exit 91
FUNCNEST=20
COMP_WORDS=(git statu) COMP_CWORD=1 COMP_LINE='git statu' COMP_POINT=9
late_frontend git statu git
printf '%s\\0' "${COMPREPLY[@]}"
printf 'FRONTEND-END\\0%s\\0%s' "$before" "$(complete -p git)"
''')
        self.assertEqual(p.returncode, 0, p.stderr)
        candidates, registration = p.stdout.split('FRONTEND-END\0')
        self.assertIn('status ', candidates.split('\0'))
        before, after = registration.split('\0')
        self.assertEqual(before, after)

    def test_ble_native_service_survives_missing_bash_completion(self):
        p = self.run_shell('bash', '''
BLE_VERSION=test-fixture
function ble/cmdinfo/complete:git { printf native-ble-response; }
source "$MODULE/completion.bash" || exit 90
# Simulate an unavailable external Bash completion installation.
__cgw_bash_ensure_native() { return 1; }
comp_words=(git status '') comp_cword=2 COMPV=''
ble/cmdinfo/complete:git
''')
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertEqual(p.stdout, 'native-ble-response')

    def test_native_completion_retry_status_is_preserved(self):
        p = self.run_shell('bash', '''
native_retry() { return 124; }
complete -F native_retry git
source "$MODULE/completion.bash" || exit 90
COMP_WORDS=(git status '') COMP_CWORD=2
COMP_LINE='git status ' COMP_POINT=11
__cgw_complete_bash git '' status
''')
        self.assertEqual(p.returncode, 124, p.stderr)

    def test_external_completion_registration_is_not_overwritten(self):
        p = self.run_shell('bash', '''
complete -C /bin/echo git
before=$(complete -p git)
source "$MODULE/completion.bash"
printf '%s\\0%s' "$before" "$(complete -p git)"
''')
        self.assertEqual(p.returncode, 0, p.stderr)
        before, after = p.stdout.split('\0')
        self.assertEqual(before, after)

    def test_existing_custom_completion_can_delegate_without_git_helpers(self):
        p = self.run_shell('bash', '''
native_probe() { COMPREPLY=('native-response'); }
complete -F native_probe git
source "$MODULE/completion.bash" || exit 90
COMP_WORDS=(git status '') COMP_CWORD=2
COMP_LINE='git status ' COMP_POINT=11
__cgw_complete_bash git '' status
printf '%s' "${COMPREPLY[0]}"
''')
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertEqual(p.stdout, 'native-response')
        self.assertEqual(p.stderr, '')

    def test_bash_cd_candidates_include_main_and_never_metadata(self):
        p = self.run_shell('bash', '''
source "$MODULE/completion.bash" || exit 90
source "$MODULE/completion.bash" || exit 91
COMP_WORDS=(git -C "$ROOT" -C main worktree cd '')
COMP_CWORD=7 COMP_LINE="git -C $ROOT -C main worktree cd " COMP_POINT=0
__cgw_complete_bash git '' cd
printf '%s\\0' "${COMPREPLY[@]}"
''', cwd=self.root)
        self.assertEqual(p.returncode, 0, p.stderr)
        self.assertEqual(set(p.stdout.rstrip('\0').split('\0')), {str(self.main), str(self.target), str(self.newline)})

    def test_bash_native_remove_is_delegated(self):
        p = self.run_shell('bash', '''
source /usr/share/bash-completion/completions/git
COMP_WORDS=(git worktree remove '') COMP_CWORD=3
COMP_LINE='git worktree remove ' COMP_POINT=20
__git_wrap__git_main git '' remove
printf '%s\\0' "${COMPREPLY[@]}"
printf 'BASELINE-END\\0'
source "$MODULE/completion.bash" || exit 90
__cgw_complete_bash git '' remove
printf '%s\\0' "${COMPREPLY[@]}"
''')
        self.assertEqual(p.returncode, 0, p.stderr)
        before, after = p.stdout.split('BASELINE-END\0')
        self.assertEqual(before, after)


if __name__ == '__main__':
    unittest.main()
