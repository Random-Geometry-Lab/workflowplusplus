
## What's this repository for?

Designing and executing experiments using [ATEAMS++](https://github.com/Random-Geometry-Lab/ATEAMSplusplus) on remote machines — specifically, our Lab's Pangolin workstation, or [MEGL](https://megl.science.gmu.edu/)'s MEGLtower workstation. **This workflow is currently compatible with ATEAMS++ version 1.1.0.**

## How do I use it?

0. Verify whether you have permission to access the remote computing resource. <details>
	* **Pangolin:** attempt to log in via `$ ssh <username>@pangolin.cos.gmu.edu`, where `<username>` is your *Pangolin* username (which should just be your first name).
	* **MEGLtower:** attempt to log in via `$ ssh <username>@megltower.mesa.gmu.edu`, where `<username>` is your *MEGLtower* username (which you will need to request from the MEGL manager).

	After you confirm access, **[create an SSH keypair for your remote host](https://cloud.ibm.com/docs/ssh-keys?topic=ssh-keys-generating-and-using-ssh-keys-for-remote-host-authentication).** We recommend using the naming pattern `<school>-<hostname>` (e.g. `gmu-pangolin`) for these keys. </details>

1. **Clone the repo** to your local machine by
	```zsh
	$ git clone https://github.com/Random-Geometry-Lab/workflowplusplus
	```

2. **Configure your access file.** <details> Whenever you create a new experiment, the workflow makes copies of the default `.pangolin` and `.megltower` config files that specify how to log into the remote machine and places them in the `.config` directory. Your `.<remote>` file should read like

		```
		REMOTEUSER=anthony				(username on remote host)
		REMOTELOCATION=gmu-pangolin		(ssh keyname for remote host)
		REMOTEHOST=pangolin				(remote host name)
		REMOTEROOT="~"					(remote experiments directory prefix)
		```
	</details>

3. **Create your experiment.** <details> Currently, this workflow supports the following [ATEAMS++ models](https://random-geometry-lab.github.io/ATEAMSplusplus/namespace_a_t_e_a_m_s_1_1models.html):

	* [`InvadedCluster`](https://random-geometry-lab.github.io/ATEAMSplusplus/class_a_t_e_a_m_s_1_1models_1_1_invaded_cluster.html)
	* [`SwendsenWang`](https://random-geometry-lab.github.io/ATEAMSplusplus/class_a_t_e_a_m_s_1_1models_1_1_swendsen_wang.html)
	* [`Invasion`](https://random-geometry-lab.github.io/ATEAMSplusplus/class_a_t_e_a_m_s_1_1models_1_1_invasion.html)
	* [`Bernoulli`](https://random-geometry-lab.github.io/ATEAMSplusplus/class_a_t_e_a_m_s_1_1models_1_1_bernoulli.html)
	* [`Glauber`](https://random-geometry-lab.github.io/ATEAMSplusplus/class_a_t_e_a_m_s_1_1models_1_1_glauber.html)

	To create an experiment, navigate to the `workflowplusplus` directory and run `./experiment`, and you'll be prompted to enter your experiment name, the model it simulates, and the desired destination (with defaults). For example, creating an experiment called `test` using the (e.g.) `InvadedCluster` ATEAMS++ model looks like

	```zsh
	$ ./experiment.sh
	Creating a new workflow++ experiment.
	control + c to quit, enter to use default value

	name            test
	model           InvadedCluster
	destination     ./experiments++/test

	created experiment test with model invadedcluster at ./experiments++/test
	```

	This creates an `experiments++` directory (if it doesn't already exist) and an `experiments++/test` directory containing template files for conducting experiments with the `InvadedCluster` algorithm.</details>

4. **Test your experiment.** <details>Navigate to the `experiments++/test` directory and run the `make test` recipe, which builds the default `simulation.cpp` file and executes `./simulation 4 4 2 TEST`, which simulates a 10-sample Markov chain using the [plaquette invaded-cluster algorithm](https://arxiv.org/abs/2507.13503) on the $`2`$-subcomplexes of $\mathbb T^4_4$, the scale-$`4`$ four-torus. **If the last argument to `./simulation` is any nonnegative integer, it will perform a length-$`10^6`$ run. This is the default length, and it can be changed in `simulation.cpp`.** <details>

5. **Configure your experiment.** <details> The `simulation.sh` file executes (a configurable number of repetitions of) your experiment at varying lattice scales. At the top of the `simulation.sh` file, you'll find the following variables:

	```zsh
	COPIES=${1:-2}				# copies at each scale; default 2
	SCALES=(3 4 5 8 11 16 22 32 45)	# lattice scales
	TOPDIMENSION=4				# dimension of ambient complex/torus
	PLAQUETTEDIMENSION=2		# dimension of sampled subcomplexes
	```

	Change these to suit your needs. In the `simulation.cpp` file, you'll find a parametrization that looks like
	
	```c++
	vector<int> corners(TOPDIMENSION, SCALE);
	Cubical COMPLEX(corners);

	Model::RingType RR(2);

	// Parametrize + initialize the model.
	Parameters PARAMETERS;
	PARAMETERS.coefficients = &RR;
	PARAMETERS.stoppingFunction = statistics::stopInvadingAt({3,4});
	PARAMETERS.dimension = PLAQUETTEDIMENSION;
	```

	For more info on configuring each `Model`, [read the documentation](https://random-geometry-lab.github.io/ATEAMSplusplus/namespace_a_t_e_a_m_s_1_1models.html); each `Model` has a default set of parameters. **As of now, most `Model`s fail silently; if you forget a parameter that does not have a default value, the `Model` will not warn you.**

	At each iteration of the Markov chain, the `Model` will update a [`ModelState`](https://random-geometry-lab.github.io/ATEAMSplusplus/struct_a_t_e_a_m_s_1_1models_1_1_model_state.html) object, yielded by the `Chain` at each iteration. [The docs have information on what data is tracked by the `ModelState` object](https://random-geometry-lab.github.io/ATEAMSplusplus/struct_a_t_e_a_m_s_1_1models_1_1_model_state.html). However, the `Chain` does _not_ store the data for you: you'll have to keep track of it yourself. For example, the invaded-cluster model keeps track of the current cochain (spin configuration) and the indices of $`d`$-cells included in the current subcomplex in the `cochain` and `includes` properties, respectively. The default strategy for storing these data is to either keep them in a sparse/compressed format (e.g. a `SparseMatrix` for storing cochains of type `SparseVector`), or to transform them and store a smaller representation:

	```c++
	vector<double> occupancy(N);
	int t=0;

	using State = models::ModelState<Model::RingType,Model::VectorType>;
	double cells = (double)C.Cells[params.dimension];

	for (State STATE : M.simulate()) {
		...

		occupancy[t] = STATE.includes.size()/cells; // transform!
		t++;
		
		...
	}
	```
	</details>

6. **Run your experiment.** <details> Though you *can* execute all the steps below on your own machine, the workflow is designed for you to set-and-forget your simulations on a remote machine.
	1. **Upload the experiment to Pangolin/MEGLtower/your remote machine.** (If required — as it is for GMU remote computing resources — connect to the VPN.) In the `experiments++/test` directory, run `make push remote=pangolin` to send a slim copy of these files to the `~/experiments++/test` directory on Pangolin; doing so with `make push remote=megltower` (or just `make push`) instead will upload them to MEGLtower. If you want to send your files to a location other than `~`, change the value of `REMOTEROOT` in the appropriate remote configuration file.
	2. **SSH into Pangolin/MEGLtower** and navigate to the directory with your experiment.
	3. **Start the simulation manager** by running `make simulate`. Your `simulation.cpp` code will be re-compiled for use on the remote machine; then, the simulation manager will begin your simulation(s) as background processes using [GNU `screen`](https://linux.die.net/man/1/screen), terminating once the last simulation completes. **After you start the manager, you can completely log out of Pangolin/MEGLtower. Doing so will not halt your simulations.** You can view a list of currently running processes using `screen -ls`, and re-attach to a given process using `screen -r <process name>`. Each simulation's name is `<experiment name>.<timestamp>`, where `<timestamp>` is the epoch time at which the experiment began. These names are configurable in the `simulation.sh` file.

		![Image of screen -ls output.](.templates/screen.png)

		The above image shows how currently-running simulations and managers appear on Pangolin/MEGLtower. To rejoin one of these processes, I would execute the

		```zsh
		$ screen -r 4torus-sw-2.simulation.1798026464
		```

		command, which shows an `<iterations completed> (<percent completed>) ——— <time elapsed> ——— <estimated ttc>` triplet, as below:

		![Image of screen -r output; time to completion.](.templates/ttc.png)
		
		You can detach from the screen *without stopping the simulation* by inputting ctrl+a+d. Once the simulation completes, its output is written to `output/tape/<timestamp>`, and its timestamp is recorded in `jobs.done.txt` for later use.

	<!-- 4. **Run statistics.** After your simulations complete, log back into Pangolin, navigate to your experiment's directory, and run `./replay.manager.pangolin.sh`. **After you start the manager, you can completely log out of Pangolin. Doing so will not halt the replays.** Much like the simulation manager, the replay manager will replay and compute statistics on all the completed simulations (i.e. all simulations whose timestamps/names are included in the `jobs.done.txt` file) as background processes and write output to `output/statistics`. As before, each simulation has its own subdirectory containing its statistical data and metadata. -->
	</details>

7. **Retrieve data from your experiment.** <details>Once your replays are complete, you can download the (compressed) statistical data from Pangolin by navigating to your experiment's directory *on your machine* and running `make pull remote=pangolin`. Doing so copies all data from your experiment's `output/statistics` directory *on Pangolin* to the `output/statistics` directory *on your machine*.</details>
<!-- 
8. **Make pictures (or tables, or whatever).** The Python scripts in the `scripts/figures` and `scripts/data` directories can automatically detect the locations of your statistical data and create pre-fab plots for them. If you want to create other data visualizations, please add them to the appropriate subdirectory of `scripts`, or create a new one to suit your needs. -->


> [!NOTE]
> **Notes on performance:** if you think your simulations or replays are taking too long, here are a few things to try. <details>
>	1. Run the `htop` command to see how tasks are consuming resources. The `CPU%` column reflects the volume of available processing resources assigned to each process, measured in terms of logical cores used (e.g. a process whose `CPU%` reading is 300% means that process is maxing out three logical cores).
>	![Image of htop output.](.templates/htop.png)
> 	If any the processes are using too many resources (e.g. two parallelized tasks are simultaneously allowed to use the same logical cores, called _oversubscription_), the processes should be restarted and the maximum number of logical cores assignable to each process divided equally among the processes. To do so, set the `OMP_MAX_THREADS` variable in `simulation.sh` to something other than its default; for example, if `OMP_MAX_THREADS=8`, each process can use _at most_ 8 logical cores. The `OMP_SCHEDULE` variable changes the OpenMP scheduling policy; by default it is set to `dynamic`, but (depending on the work required by your program) [changing the policy](https://www.openmp.org/spec-html/5.0/openmpse49.html) may also provide improvement in some cases.
>
> 2. ATEAMS (and the specialized version of SparseRREF on which it runs) look for pre-defined macros in the compilation stage to speed up loops and better divide tasks across processors.
> 		* The `ATEAMS_DEFAULT_TASK_THREAD_RATIO` preprocessor macro hard-codes the ratio of tasks to threads (i.e. logical cores) that must be exceeded before parallelism is enabled for various iterative processes. By default, this ratio is 4:1 (tasks:threads); depending on the number of tasks and the number of threads, increasing this ratio (and thus reducing scheduling overhead) may help for smaller workloads, and decreasing it may help for larger (or more computationally imbalanced) ones. If this setting is changed (e.g. by `#define ATEAMS_DEFAULT_TASK_THREAD_RATIO 2`) it must be defined _before_ importing ATEAMS++ or any of its dependencies.
>		* The `ATEAMS_DEFAULT_REDUCTION_METHOD` preprocessor macro hard-codes the SparseRREF matrix reduction method(relevant primarily for the Swendsen–Wang and invaded-cluster models); its default value is `1`, meaning SparseRREF determines the standard RREF up to row permutation. Changing this value to `0` (e.g. by `#define ATEAMS_DEFAULT_REDUCTION_METHOD 0`) will use an alternate reduction method that has, historically, given inferior performance in ATEAMS++'s use case as compared to method `1`. See [the SparseRREF docs](https://github.com/munuxi/SparseRREF/) for more.
>		* The `ATEAMS_LOOP_CONFIG` preprocessor macro, if defined, tells ATEAMS that the following information is already defined:
>
>			1. The top dimension of the complex, stored in a variable called `TopDimension`; usually defined as a preprocessor macro.
>			2. The sample dimension of the complex, stored in a variable called `SampleDimension`; usually defined as a preprocessor macro.
>			3. The total number of cells in the complex, stored in a variable called `TotalCells`; usually defined as a preprocessor macro.
>			4. The number of cells per dimension, stored in an `inline constexpr std::array` called `CellsByDimension`.
>			5. The "breaks" of each Complex, an `inline constexpr std::array<std::array>` called `BreaksByDimension` storing the index pairs between which the cells of each dimension are stored in the full boundary matrix.
>			6. The "offsets" of each Complex, an `inline constexpr std::array` called `OffsetsByDimension` which, at index $d$, stores the number of cells in the complex of dimension $\leq d$.
>
>			For example, `#include`ing the following as a header _before `#include`ing ATEAMS or its dependencies_ when performing an experiment sampling 1-dimensional subcomplexes of the 2-dimensional, scale-3 discrete torus will trigger the use of pre-defined loop constants:
>
>			```C++
>			#pragma once
>			#include <array>
>
>			#define ATEAMS_LOOP_CONFIG
>
>			// Declare the top dimension and sample dimension of the Complex.
>			#define TopDimension 2
>			#define SampleDimension 1
>
>			// Declare the total number of cells in the Complex.
>			#define TotalCells 36
>			inline constexpr std::array<int,3> CellsByDimension = { 9, 18, 9 };
>			inline constexpr std::array<std::array<int,2>,3> BreaksByDimension = {{ { 0, 9 }, { 9, 27 }, { 27, 36 }  }};
>			inline constexpr std::array<int,3> OffsetsByDimension = { 9, 27, 36 };
>			```
>
>			Given a top dimension and sample dimension, [the `Complex::toFile()` class method](https://random-geometry-lab.github.io/ATEAMSplusplus/class_a_t_e_a_m_s_1_1complexes_1_1_complex.html#aa160e37ad0ae31a68046d5dc76064cb6) will output a properly-formatted header file containing the above information for whatever complex it encodes. Note that the performance gained by using this feature is often minimal.</details>