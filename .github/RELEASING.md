# How to release Cymunk

A release is built, tested and uploaded to [PyPI](https://pypi.org/) by
[release.yml](workflows/release.yml). Nothing is uploaded until an admin publishes a release on GitHub
**and** approves the upload.

## Only one time

You need to be an admin of `kivy/cymunk`, and you need an account on PyPI.

1. On GitHub, open **Settings → Environments → New environment** and call it `pypi`.
2. In that environment, turn on **Required reviewers**, add the people who may release, and save.
3. On PyPI, open [Publishing](https://pypi.org/manage/account/publishing/), go to
   **Add a new pending publisher → GitHub**, and fill in:

    | Field | Value |
    |---|---|
    | PyPI Project Name | `cymunk` |
    | Owner | `kivy` |
    | Repository name | `cymunk` |
    | Workflow name | `release.yml` |
    | Environment name | `pypi` |

There is no password or token to store. PyPI knows this workflow and trusts it. After the first upload,
the project belongs to the account that added the publisher. Add the other maintainers there.

## For every release

1. Check that `version` in [setup.py](../setup.py) is the version you want.
2. Rehearse it: **Actions → Release → Run workflow**. This builds and tests everything, but uploads
   nothing.
3. Open **Releases → Draft a new release**. Make a new tag that is the same as the version, such as
   `1.0.0`, write what is new, and click **Publish release**.
4. When everything is built, GitHub asks for your approval. Open the run under **Actions**, click
   **Review deployments**, choose `pypi`, and approve it.
5. Try it: `python -m pip install cymunk`
6. Raise `version` in `setup.py`, for example to `1.0.1`. Otherwise the test builds of the next nights
   look older than the release.

If the upload stops halfway, click **Re-run failed jobs**. A version can be uploaded only one time. If
something is wrong with it, fix it and release the next version.

KivEnt uses Cymunk, so release Cymunk first. KivEnt is built for one version of Cymunk, so it needs a
new release too before it can use a new Cymunk.

## Good to know

- The iOS wheels aren't uploaded for now. They are in the test builds.
- GitHub stops the nightly builds when nothing happens in the repository for 60 days. To start them again, open
  **Actions → Wheels** and click **Enable workflow**.
