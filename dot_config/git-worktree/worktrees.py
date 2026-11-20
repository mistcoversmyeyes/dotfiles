"""NUL-delimited registered-worktree queries for the shell integration."""
import os
import subprocess
import sys


def worktrees(prefix):
    result = subprocess.run(
        ['git', *prefix, 'worktree', 'list', '--porcelain', '-z'],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE,
    )
    if result.returncode:
        sys.stderr.buffer.write(result.stderr)
        raise ValueError('cannot enumerate registered worktrees')
    entries = []
    for record in result.stdout.split(b'\0\0'):
        fields = record.split(b'\0')
        if not fields[0].startswith(b'worktree ') or b'bare' in fields:
            continue
        root = os.fsdecode(fields[0][9:])
        head = next((os.fsdecode(x[5:]) for x in fields if x.startswith(b'HEAD ')), '')
        branch = next((os.fsdecode(x[7:]) for x in fields if x.startswith(b'branch ')), '')
        if branch.startswith('refs/heads/'):
            branch = branch[11:]
        label = '[' + branch + ']' if branch else '(detached HEAD)'
        entries.append((root, head[:9], label))
    return entries


def context_cwd(prefix):
    directory = os.getcwd()
    index = 0
    while index < len(prefix):
        option = prefix[index]
        if option in ('-C', '-c'):
            value = prefix[index + 1]
            if option == '-C' and value:
                # Match chdir traversal before interpreting subsequent '..'.
                directory = os.path.realpath(os.path.join(directory, value))
            index += 2
        else:
            index += 1
    return directory


def printable(value):
    return ''.join(char if char.isprintable() else '\\x%02x' % ord(char) for char in value)


def query(operation, prefix, target=None):
    entries = worktrees(prefix)
    if operation == 'resolve':
        identity = os.path.realpath(os.path.join(context_cwd(prefix), target))
        for root, _, _ in entries:
            if os.path.realpath(root) == identity:
                if not os.path.isdir(root):
                    raise ValueError('registered worktree directory no longer exists')
                return [root]
        raise ValueError('target is not a registered worktree root')
    fields = []
    for root, head, label in entries:
        if os.path.isdir(root):
            fields.extend((root, printable(head), printable(label)))
    return fields


def main(args):
    try:
        operation, count, *values = args
        count = int(count)
        if count < 0 or len(values) < count:
            raise ValueError('invalid query argument count')
        prefix, rest = values[:count], values[count:]
        if operation not in ('resolve', 'records') or len(rest) != (operation == 'resolve'):
            raise ValueError('invalid query arguments')
        fields = query(operation, prefix, rest[0] if rest else None)
        # Construct the entire reply before emitting anything on failure.
        output = b''.join(os.fsencode(field) + b'\0' for field in fields)
        sys.stdout.buffer.write(output)
    except (OSError, ValueError, IndexError) as error:
        print('git worktree cd: ' + str(error), file=sys.stderr)
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
