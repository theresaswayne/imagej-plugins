//@File(label = "Input directory", style = "directory") inputDir
//@File(label = "Output directory", style = "directory") outputDir
//@String (label = "File suffix", value = ".ome.tiff") fileSuffix
//@Integer(label = "Lower threshold for measurement", value = 1, style = "spinner") lower
//@Integer(label = "Upper threshold for measurement",value = 2, style = "spinner") upper
//@File(label = "Weka classifier .model file", style = "file") classifier

// ---- Setup ----

while (nImages>0) { // clean up open images
	selectImage(nImages);
	close();
}
run("Clear Results");
print("\\Clear"); // clear Log window
roiManager("reset");
//setBatchMode(true); // faster performance but interferes with snapshot of composite
run("Bio-Formats Macro Extensions"); // support native microscope files
run("Set Measurements...", "area display limit redirect=None decimal=3");

// get date and time for timestamped results
getDateAndTime(year, month, dayOfWeek, dayOfMonth, hour, minute, second, msec);
startTime = getTime();
month = month+1;
timeString = "" + year + "-" + month + "-" + dayOfMonth + "-" + hour + "-" + minute; // must start with an empty string

// get time for runtime measurement
startTime = getTime();

// ---- Run ----

print("Starting");

// Call the processFolder function, including the parameters collected at the beginning of the script

processFolder(inputDir, outputDir, fileSuffix, classifier, lower, upper);

// save results
resultsName = basename + "_results.csv";
saveAs("Results", outputFolder + File.separator + resultsName);

// Clean up images and get out of batch mode

while (nImages > 0) { // clean up open images
	selectImage(nImages);
	close(); 
}
setBatchMode(false);

time = getTime();
elapsedTime = (time - startTime)/1000;
print("Finished in ", elapsedTime , " sec");


// ---- Functions ----

function processFolder(input, output, suffix, classifier, lower, upper) {

	// this function searches for files matching the criteria and sends them to the processFile function
	filenum = -1;
	print("Processing folder", input);
	// scan folder tree to find files with correct suffix
	list = getFileList(input);
	list = Array.sort(list);
	for (i = 0; i < list.length; i++) {
		if(File.isDirectory(input + File.separator + list[i])) {
			processFolder(input + File.separator + list[i], output, suffix, classifier, lower, upper); // handles nested folders
		}
		if(endsWith(list[i], suffix)) {
			filenum = filenum + 1;
			processFile(input, output, list[i], filenum, classifier, lower, upper); // passes the filename and parameters to the processFile function
		}
	}
} // end of processFolder function


function processFile(inputFolder, outputFolder, fileName, fileNumber, classifier, lower, upper) {
	
	// this function processes a single image
	
	path = inputFolder + File.separator + fileName;
	print("Processing file",fileNumber," at path" ,path);	

	// determine the name of the file without extension
	dotIndex = lastIndexOf(fileName, ".");
	basename = substring(fileName, 0, dotIndex); 
	extension = substring(fileName, dotIndex);
	
	print("File basename is",basename);
	
	// open the file
	run("Bio-Formats", "open=&path");
	
	// run trainable weka pre-trained model 
	run("Trainable Weka Segmentation"); 
	 
	// wait for the plugin to load 
	wait(3000); 
	selectWindow("Trainable Weka Segmentation v4.0.0"); 
	print("loading",classifier);
	call("trainableSegmentation.Weka_Segmentation.loadClassifier", classifier); 
	call("trainableSegmentation.Weka_Segmentation.getResult"); 
	wait(3000); 
	 
	// save the output 
	selectWindow("Classified image"); 
	outputName = basename + "_classified.tif"; 
	saveAs("tiff", outputFolder + File.separator + outputName); 
	
	// measure the area
	selectWindow(outputName);
	run("Select None");
	setThreshold(lower, upper);
	run("Measure");
	close(); 
	 
	selectWindow("Trainable Weka Segmentation v4.0.0"); 
	close();
	
	// save the output
	outputName = basename + "_processed.tif";
	saveAs("tiff", outputFolder + File.separator + outputName);
	close();
	
	// clean up
	while (nImages > 0) { // clean up open images
		selectImage(nImages);
		close(); 
	}
} // end of processFile function

