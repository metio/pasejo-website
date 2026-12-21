---
title: "Use pasejo with Git"
description: "Keep a store in a Git repository, with diff and merge drivers."
weight: 15
aliases:
  - /guides/how-to-use-pasejo-with-git/
---

`pasejo` allows running arbitrary commands during the `pull` and `push` [hook phases](how-to-use-hooks.md). This can be used to integrate with Git, e.g., by calling `git pull` and `git push`.

## Set up a Git store

To use `pasejo` with Git, you first need to create a Git repository that will serve as your store. You can do this by running the following command:

```shell
git init /path/to/your/repo
```

This command initializes a new Git repository at the specified path. Make sure to replace `/path/to/your/repo` with the actual path where you want to create the repository. Once the repository is created, you can add a `pasejo` store into it and enable synchronization:

```shell
pasejo store add --path /path/to/your/repo/pasejo.store --name my-git-store
pasejo hook set --store my-git-store --pull 'git pull' --push 'git add %p' --push 'git commit --message "automated pasejo commit"' --push 'git push'
```

The first command registers a new store named `my-git-store` at the specified path, and the second attaches the Git hooks to it. The hooks are set with `--store my-git-store` because pasejo otherwise picks the default store, or the first registered one, which is a different store if you already have one. Make sure that the path points inside a valid Git repository. The filename `pasejo.store` can be any name you choose, and it's safe to pick any path within your Git repository.

pasejo serializes operations on a store through a lock file next to it, named after the store file with `.lock` appended (`pasejo.store.lock` here). The file carries no data and must not be committed, so exclude it from the repository:

```shell
echo 'pasejo.store.lock' >> /path/to/your/repo/.gitignore
```

## Use the Git store

Once initialized, you can use the `pasejo` commands to manage your secrets as usual. For example, you can add secrets, show them, and so on:

```shell
pasejo secret add --store my-git-store some-secret
pasejo secret show --store my-git-store some-secret
```

When you make changes to your secrets, `pasejo` will automatically track these changes in the Git repository and push changes to the remote repository if configured. Likewise, it will pull changes from the remote repository before running any command that would interact with a store, like `pasejo secret show ...`.

## Configure git diff

To configure `git diff` to show the differences between two versions of a store, you can use the following commands:

```shell
# use the same file extension as the store file you registered previously
echo '*.store diff=pasejo' >> /path/to/your/repo/.gitattributes

# declare that pasejo files are binary files
git -C /path/to/your/repo config --local diff.pasejo.binary true

# configure the text conversion command for pasejo files
git -C /path/to/your/repo config --local diff.pasejo.textconv "pasejo store decrypt --yes-i-know --store my-git-store --store-path"
```

## Configure git merge

To configure `git merge` to handle conflicts in `pasejo` stores, you can set up a custom merge driver. This allows Git to use `pasejo` to resolve conflicts when merging changes from different branches.

```shell
# use the same file extension as the store file you registered previously
echo '*.store merge=pasejo' >> /path/to/your/repo/.gitattributes

# declare that pasejo files are binary files
git -C /path/to/your/repo config --local merge.pasejo.driver "pasejo store merge --store my-git-store --common-ancestor %O --current-version %A --other-version %B"
```
