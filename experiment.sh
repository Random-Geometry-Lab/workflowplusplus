#!/bin/zsh

######################################################################################
## EXPERIMENT TEMPLATE                                                              ##
##                                                                                  ##
## This executable creates a new directory with most of the machinery required      ##
## to run ATEAMS experiments locally or on remote machines. Currently, this file    ##
## configures experiments to run on GMU's HOPPER high-performance compute cluster   ##
## or on the Pangolin networked desktop workstation. Please edit this file to       ##
## meet your needs.                                                                 ##
######################################################################################

TEMPLATE="./.templates"

################################################################################
## When executed, prompts the user to input information about the experiment. ##
################################################################################

DIM="$(tput dim)"
BOLD="$(tput bold)"
STOP="$(tput sgr0)"

dimface() {
	printf "%s%s%s" "$(tput dim)" "$*" "$(tput sgr0)"
}

boldface() {
	printf "%s%s%s" "$(tput bold)" "$*" "$(tput sgr0)"
}


width=15


printf "\n\n%s\n%s\n\n" "$(boldface 'Creating a new workflow++ experiment.')" "$(dimface 'control + c to quit, enter to use default value')"

# Experiment name.
experiment="test"
printf "%-${width}s ${DIM}%s${STOP}${BOLD}\r" "name" $experiment
tput hpa $(( width + 1 ))
read -r userinput
experiment="${userinput:-$experiment}"
printf "${STOP}"

# Experiment model.
MODEL="Bernoulli"
printf "%-${width}s ${DIM}%s${STOP}${BOLD}\r" "model" $MODEL
tput hpa $(( width + 1 ))
read -r userinput
MODEL="${userinput:-$MODEL}"
MODEL=$(echo $MODEL | tr "[:upper:]" "[:lower:]")
printf "${STOP}"

# Experiment destination.
directory="./experiments++/${experiment}"
printf "%-${width}s ${DIM}%s${STOP}${BOLD}\r" "destination" $directory
tput hpa $(( width + 1 ))
read -r userinput
directory="${userinput:-$directory}"
printf "${STOP}"

directory="./experiments++/$experiment"
mkdir -p $directory


########################################################################
## Load arguments from the outer config file to get the user's email. ##
########################################################################
# source $TEMPLATE/.pangolin && export $(grep --regexp ^[A-Z] $TEMPLATE/.pangolin | cut -d= -f1)


##############################################
## Copies default directories into place.   ##
##############################################
mkdir -p $directory/output
mkdir -p $directory/output/figures
mkdir -p $directory/output/statistics
mkdir -p $directory/output/tape
# mkdir -p complexes



##############################################################################
## Each individual run (using the `Chain` and `Recorder` classes of ATEAMS) ##
## ingests templated JSON and stores data about the computation after it's  ##
## completed. The `simulation.py` file contains more information.             ##
##############################################################################

cp $TEMPLATE/metadata.h $directory/metadata.h

makefile="$(cat $TEMPLATE/Makefile)"
makefile="EXPERIMENT = ${experiment}\n${makefile}"
echo "${makefile}" >> $directory/Makefile

zsheader="#!/bin/zsh\nexperiment=${experiment}\n\n"

############################
## Simulation (Arbitrary) ##
############################
simulator="$(cat $TEMPLATE/.simulation.txt)"
simulator="${zsheader}${simulator}"
echo "$simulator" >> $directory/simulation.sh
chmod +x $directory/simulation.sh

manager="$(cat $TEMPLATE/.simulation.manager.txt)"
manager="${zsheader}${manager}"
echo "$manager" >> $directory/simulation.manager.sh
chmod +x $directory/simulation.manager.sh


##############################################################################
## Copy template files for lattice creation, temperature distribution and   ##
## assignment, simulation, replays, and remote resource configuration.      ##
##############################################################################
cp -a $TEMPLATE/.models/$MODEL/. $directory/
cp -r $TEMPLATE/.scripts $directory/scripts
cp -r .config $directory/.config

cp $TEMPLATE/.summary.md $directory/summary.md
cp $TEMPLATE/.template.gitignore $directory/.gitignore

# Title the experiment file.
echo "## \`$experiment\`" >> $directory/summary.md

printf "\ncreated experiment ${BOLD}%s${STOP} with model ${BOLD}%s${STOP} at ${BOLD}%s${STOP}\n\n" "${experiment}" "${MODEL}" "${directory}"

