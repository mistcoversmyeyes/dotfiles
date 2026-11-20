"""Behavior checks against real Git and isolated Bash/Zsh processes."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

REPO = Path(__file__).resolve().parents[1]
MODULE = REPO / 'dot_config/git-worktree'


class Navigation(unittest.TestCase):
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
            for target in ('"$MAIN/subdir"', '"$ROOT"', '"$ROOT/missing"', 'feature'):
                with self.subTest(shell=shell, target=target):
                    p = self.run_shell(shell, 'OLDPWD=sentinel; git worktree cd ' + target +
                                       ' && exit 99; printf "%s\\0%s" "$PWD" "$OLDPWD"')
                    self.assertEqual(p.returncode, 0, p.stderr)
                    self.assertEqual(p.stdout, str(self.main) + '\0sentinel')

    def test_relative_context_symlink_and_newline(self):
        for shell in ('bash', 'zsh'):
            cases = [('git -C "$ROOT" -C main worktree cd ../link', self.target),
                     ('git -C "" worktree cd ../link', self.target),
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


if __name__ == '__main__':
    unittest.main()
