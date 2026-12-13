//@File(label = "Input directory", style = "directory") inputDir
//@File(label = "Output directory", style = "directory") outputDir
//@String (label = "File name contains:", value = "A1") containString
//@Integer(label="Pseudo flat-field correction radius (pixels):", value = 40) PFFC_RADIUS
//@Double(label="Pixel size (microns):", value = 1.65) PIXSIZE
//@Integer(label="Variance filter radius (pixels):", value = 20) VAR_RADIUS
//@Integer(label="Upper threshold for variance image:", value = 1) THRESH
//@Integer(label="Minimum wound size (microns^2):", value = 100000) MIN_SIZE

// scratch assay, single image -- analyzes a single 2D dataset by well name from images within a folder
// Input: A folder of phase-contrast TIFFs; each image = one timepoint (designed for Cytation images; e.g. your stitched images); the folder can contain multiple wells of data
// Output: Results table and ROIset for that dataset
// Method based on the Wound Healing Tool (RRID:SCR_025260) by Volker Baecker

//  -------- Suggested text for acknowledgement by core facility users -----------
//   "These studies used the Confocal and Specialized Microscopy Shared Resource 
//   of the Herbert Irving Comprehensive Cancer Center at Columbia University, 
//   funded in part through the NIH/NCI Cancer Center Support Grant P30CA013696."

//  TO USE: Open this file in Fiji and click Run. 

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
roiManager("reset");
run("Clear Results");

// set up measurements
run("Set Measurements...", "area bounding feret's stack display redirect=None decimal=2");

// open as virtual stack that does not care about the differing sizes
File.openSequence(inputDir, "virtual filter="+containString);

// get the filename
stackName = getTitle();

// set scale
Stack.setXUnit("micron");
run("Properties...", "pixel_width="+PIXSIZE+" pixel_height="+PIXSIZE+" voxel_depth="+PIXSIZE);

// smooth background -- output has PFFC prepended to name
run("Pseudo Flat Field Correction (2D/3D)", "flatfieldradius="+PFFC_RADIUS+" force2dfilter=true activechannelonly=false showbackgroundimage=false stackslice=1");

pffcName = "PFFC_" + stackName;

// run Variance filter with radius 20; output will be in same window
selectWindow(pffcName);
run("Variance...", "radius="+VAR_RADIUS+" stack");

// convert filtered image to 8-bit, scaled; output will be in same window
selectWindow(pffcName);
resetMinAndMax; // not necessary if not scaling
//setOption("ScaleConversions", true); not necessary if using absolute thresh
run("8-bit");

// threshold to 1 and convert to a mask with empty area as foreground; output will be in same window
selectWindow(pffcName);
setThreshold(0, THRESH);
//setThreshold(0, 1, "raw"); // seems to work same as without raw
run("Convert to Mask", "background=Light black stack");

//maskName = "MASK_" + pffcName; // in this case it has the same name
maskName = pffcName;

// binary Open to get rid of small white structures in the cell layer; output in same window
selectWindow(maskName);
run("Options...", "iterations=3 count=1 black do=Open stack");

// Analyze particles over 100000 um2, adding to ROI mgr
selectWindow(maskName);
run("Select None");
run("Analyze Particles...", "size="+MIN_SIZE+"-Infinity display clear add stack"); 

// save results and ROIs
roiManager("Deselect");
roiName = containString + "_RoiSet.zip";
roiManager("Save", outputDir + File.separator + roiName);
resultsName = containString + "_Results.csv";
selectWindow("Results");
saveAs("Results", outputDir + File.separator + resultsName);

