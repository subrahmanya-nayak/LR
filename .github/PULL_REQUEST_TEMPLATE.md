<!--

Please fill in the appropriate checklist below (delete whatever is not relevant).
These are the most common things requested on pull requests (PRs).

Remember that PRs should be made against the dev branch, unless you're preparing a pipeline release.

-->

If you'd like to write some code, the standard workflow is as follows:

Check that there isn't already an issue about your idea in the issues to avoid duplicating work. If there isn't one already, please create one so that others know you're working on this
Fork the  repository to your GitHub account
Make the necessary changes / additions within your forked repository following Pipeline conventions
Use nf-core schema build and add any new parameters to the pipeline JSON schema (requires nf-core tools >= 1.10).
Submit a Pull Request against the dev branch and wait for the code to be reviewed and merged
If you're not used to this workflow with git, you can start with some docs from GitHub or even their excellent git resources.







## PR checklist

- [ ] This comment contains a description of changes (with reason).
- [ ] If you've fixed a bug or added code that should be tested, add tests!
- [ ] If you've added a new tool - have you followed the pipeline conventions in the  [ ] If necessary, also make a PR on the nf-lly-LR-RNAseq _branch_ on the [nf-core/test-datasets](https://github.com/nf-core/test-datasets) repository.
- [ ] Make sure your code lints (`nf-core lint`).
- [ ] Ensure the test suite passes (`nextflow run . -profile test,docker --outdir <OUTDIR>`).
- [ ] Usage Documentation in `docs/usage.md` is updated.
- [ ] Output Documentation in `docs/output.md` is updated.
- [ ] `CHANGELOG.md` is updated.
- [ ] `README.md` is updated (including new tool citations and authors/contributors).


Pipeline contribution conventions
To make the nf-lly-LR-RNAseq code and processing logic more understandable for new contributors and to ensure quality, we semi-standardise the way the code and other contributions are written.

Adding a new step
If you wish to contribute a new step, please use the following coding standards:

Define the corresponding input channel into your new process from the expected previous process channel
Write the process block (see below).
Define the output channel if needed (see below).
Add any new parameters to nextflow.config with a default (see below).
Add any new parameters to nextflow_schema.json with help text (via the nf-core schema build tool).
Add sanity checks and validation for all relevant parameters.
Perform local tests to validate that the new code works as expected.
If applicable, add a new test command in .github/workflow/ci.yml.
Update MultiQC config assets/multiqc_config.yml so relevant suffixes, file name clean up and module plots are in the appropriate order. If applicable, add a MultiQC module.
Add a description of the output files and if relevant any appropriate images from the MultiQC report to docs/output.md.
Default values
Parameters should be initialised / defined with default values in nextflow.config under the params scope.

Once there, use nf-core schema build to add to nextflow_schema.json.

Default processes resource requirements
Sensible defaults for process resource requirements (CPUs / memory / time) for a process should be defined in conf/base.config. These should generally be specified generic with withLabel: selectors so they can be shared across multiple processes/steps of the pipeline. A nf-core standard set of labels that should be followed where possible can be seen in the nf-core pipeline template, which has the default process as a single core-process, and then different levels of multi-core configurations for increasingly large memory requirements defined with standardised labels.

The process resources can be passed on to the tool dynamically within the process with the ${task.cpu} and ${task.memory} variables in the script: block.

Naming schemes
Please use the following naming schemes, to make it easy to understand what is going where.

initial process channel: ch_output_from_<process>
intermediate and terminal channels: ch_<previousprocess>_for_<nextprocess>
Nextflow version bumping
If you are using a new feature from core Nextflow, you may bump the minimum required version of nextflow in the pipeline with: nf-core bump-version --nextflow . [min-nf-version]

Images and figures
For overview images and other documents we follow the nf-core style guidelines and examples.

GitHub Codespaces
This repo includes a devcontainer configuration which will create a GitHub Codespaces for Nextflow development! This is an online developer environment that runs in your browser, complete with VSCode and a terminal.

To get started:

Open the repo in Codespaces
Tools installed
nf-core
Nextflow
Devcontainer specs:

DevContainer config
Dockerfile



