
#include <ATEAMS++.h>

#include <SparseRREF/sparse_mat.h>
#include <SparseRREF/sparse_vec.h>

#include <chrono>
#include "metadata.h"

using namespace ATEAMS;
using namespace std;

using Model = models::SwendsenWang<Zp>;
using Parameters = models::ModelParameters;

using Cubical = complexes::Cubical<Model::RingType>;
using Chain = statistics::Chain<Model>;
using State = Chain::State;

int main(int argc, char* argv[]) {
	// cmd
	int SCALE = std::stoi(argv[1]);
	int TOPDIMENSION = std::stoi(argv[2]);
	int PLAQUETTEDIMENSION = std::stoi(argv[3]);
	string TIMESTAMP = (string)argv[4];

	// Prep metadata.
	METADATA META;
	META.TIMESTAMP = TIMESTAMP;

	// Set the number of iterations here so we know whether we're testing or not.
	int N;
	if (TIMESTAMP == "TEST") {
		META.localize(TIMESTAMP);
		N = 10;
	} else {
		META.localize(std::stoi(TIMESTAMP));
		N = 1000000;
	}
	
	// Construct a cubical complex.
	vector<int> corners(TOPDIMENSION, SCALE);
	Cubical COMPLEX(corners);

	Model::RingType RR(3);

	// Parametrize + initialize the model.
	Parameters PARAMETERS;
	PARAMETERS.coefficients = &RR;
	PARAMETERS.temperatureFunction = statistics::selfdual(&RR);
	PARAMETERS.dimension = PLAQUETTEDIMENSION;

	Model MODEL(&COMPLEX, PARAMETERS);
	Chain CHAIN(&MODEL, N);

	// Data storage.
	vector<int> energy(N);
	vector<int> occupied(N);
	vector<int> satisfied(N);

	int t=0;
	auto start = chrono::steady_clock::now();

	for (State STATE : CHAIN.simulate()) {
		energy[t] = STATE.energy;
		occupied[t] = STATE.occupied;
		satisfied[t] = STATE.satisfied;
		t++;

		// Fake a progress bar.
		cout << estimatedTTC(start, t, N);
	}
	cout << endl;

	auto end = chrono::steady_clock::now();

	// Write data to file FIRST, since the simulation manager looks for the
	// metadata file before compressing; otherwise, the script errors, since
	// the files are so big.
	ATEAMS::DataWriter writer;
	writer.write(occupied, std::format("output/tape/{}/{}.txt", TIMESTAMP, "occupied"));
	writer.write(satisfied, std::format("output/tape/{}/{}.txt", TIMESTAMP, "satisfied"));
	writer.write(energy, std::format("output/tape/{}/{}.txt", TIMESTAMP, "energy"));

	// Add the parameters we care about to the metadata.
	META.MODEL = MODEL.name;
	META.PARAMETERS["FIELD"] = PARAMETERS.coefficients->characteristic;
	META.PARAMETERS["TOPDIMENSION"] = TOPDIMENSION;
	META.PARAMETERS["PLAQUETTEDIMENSION"] = PLAQUETTEDIMENSION;
	META.PARAMETERS["SCALE"] = SCALE;
	META.PARAMETERS["ITERATIONS"] = N;
	META.PARAMETERS["TEMPERATURE"] = PARAMETERS.temperatureFunction(0);

	// Localize the time; compute the time-to-completion; write to file.
	META.ttc(start, end);
	META.write(std::format("output/tape/{}/metadata.json", TIMESTAMP));
	
	return 0;
}


