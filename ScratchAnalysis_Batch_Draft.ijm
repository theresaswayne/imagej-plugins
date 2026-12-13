//@File(label = "Input directory", style = "directory") inputDir
//@File(label = "Output directory", style = "directory") outputDir
//@String (label = "File name contains:", value = "foo") containString
//@String (label = "File suffix", value = ".tif") fileSuffix
//@int(label="Some numerical parameter:")  numericalParameter

// scratch_batch.ijm
// ImageJ/Fiji script to analyze a batch of image folders
// Input: A phase-contrast TIFF stacks, each representing a well(designed for Cytation images stacked by another macro; e.g. your stitched images)
// Modified from the ImageJ batch macro template by Theresa Swayne, 2026
// Method based on the Wound Healing Tool (RRID:SCR_025260) by Volker Baecker
//  -------- Suggested text for acknowledgement by core facility users -----------
//   "These studies used the Confocal and Specialized Microscopy Shared Resource 
//   of the Herbert Irving Comprehensive Cancer Center at Columbia University, 
//   funded in part through the NIH/NCI Cancer Center Support Grant P30CA013696."

// TO USE: Place all input images in the input folder.
// 	Create a folder for the output files. 

//  Run the script in Fiji. 

// ---- Setup ----

while (nImages>0) { // close all open images
	selectImage(nImages);
	close();
}
run("Collect Garbage"); // helps to clear memory
print("\\Clear"); // clear Log window
startTime = getTime(); // keep track of time
setBatchMode(true); // faster performance 
run("Bio-Formats Macro Extensions"); // support native microscope files

// ---- Run ----

print("Processing ",fileSuffix,"images in folder", inputDir);

// call the processFolder function, including the parameters collected at the beginning of the script
// returns the number of files processed 
n = processFolder(inputDir, outputDir, fileSuffix, numericalParameter);

// clean up
while (nImages > 0) { // close all open images
	selectImage(nImages);
	close(); 
}
setBatchMode(false);

// report processing time
time = getTime();
elapsedTime = (time - startTime)/1000;
print("Processed",n,"images in ", elapsedTime , " sec");

// save log
selectWindow("Log");
saveAs("text", outputDir + File.separator + "Batch_Log.txt");

// ---- Functions ----

function processFolder(input, output, suffix, param) {
	// this function searches for files matching the criteria and sends them to the processFile function

	filenum = 0;
	print("Processing folder", input);
	// scan folder tree to find files with correct suffix
	list = getFileList(input);
	list = Array.sort(list);
	for (i = 0; i < list.length; i++) {
		if(File.isDirectory(input + File.separator + list[i])) {
			processFolder(input + File.separator + list[i], output, suffix, param); // handles nested folders
		}
		if(endsWith(list[i], suffix)) {
			filenum = filenum + 1;
			processFile(input, output, list[i], filenum, param); // passes the filename and parameters to the processFile function
		}
	}
	return filenum;
} // end of processFolder function

function processFile(inputFolder, outputFolder, fileName, fileNumber, parameter) {
	// this function processes a single image
	
	path = inputFolder + File.separator + fileName;

	// determine the name of the file without extension -- support ome tiff
    if(endsWith(fileName, ".ome.tiff")){
	    basename_temp = File.getNameWithoutExtension(fileName);
	    basename = File.getNameWithoutExtension(basename_temp);
	    extension = ".ome.tiff";
    }
    else{
		dotIndex = lastIndexOf(fileName, ".");
	    basename = File.getNameWithoutExtension(basename);
		extension = substring(fileName, dotIndex);
    }

	print("Processing image",fileNumber," at path" ,path, "with basename",basename, "and extension",extension );	
	
	// open the file
	run("Bio-Formats", "open=&path");

	// ---- Insert your processing steps here! ---- 
	
	// save the output
	outputName = basename + "_processed.tif";
	saveAs("tiff", outputFolder + File.separator + outputName);
	close();
	
	// clean up
	while (nImages > 0) { // close all open images
		selectImage(nImages);
		close(); 
		}
	run("Collect Garbage"); // helps to clear memory
} // end of processFile function


	