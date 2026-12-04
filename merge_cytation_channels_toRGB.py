#@ File (label = "Input directory", style = "directory") inDir
#@ File (label = "Output directory", style = "directory") outDir
#@ String(label="Image File Extension", required=false, value=".tif") image_extension
#@ String  (label = "C1 name contains", value = "Red") C1name
#@ String  (label = "C2 name contains", value = "Green") C2name
#@ String  (label = "C3 name contains", value = "Blue") C3name

# merge exactly 3 channels, 16 bit, from Cytation color brightfield images, to RGB
# limitations: not recursive; images are matched by order, not filename

#  -------- Suggested text for acknowledgement by core facility users -----------
#   "These studies used the Confocal and Specialized Microscopy Shared Resource 
#   of the Herbert Irving Comprehensive Cancer Center at Columbia University, 
#   funded in part through the NIH/NCI Cancer Center Support Grant P30CA013696."


# ---- Setup ----

import os
import math
import io
from net.imglib2.view import Views
from ij import IJ, ImagePlus, ImageStack, WindowManager
from ij.process import ImageProcessor, FloatProcessor, StackProcessor, ImageConverter
import string
from ij.plugin import RGBStackMerge, RGBStackConverter
from java.lang import System

# Record start time
start_time = System.nanoTime()
print "Started at",start_time

# start with clean slate
image_ids = WindowManager.getIDList()

if image_ids:
	for img_id in image_ids:
		imp = WindowManager.getImage(img_id)
		# Optional: Mark as saved to prevent "Save changes?" popups
		imp.changes = False 
		imp.close()
        	
# Create the arrays first

# ---- Find image files ---- 
inputDir = str(inDir) # convert the directory object into a string
outputDir = str(outDir)
fnames = [] # empty array for filenames

# set up arrays for channels
C1 = []
C2 = []
C3 = []

# get full file list
for fname in os.listdir(inputDir):
	if fname.startswith("."): # avoid dotfiles that have the extension and filename filter
		continue
	if fname.endswith(image_extension):
		#fnames.append(os.path.join(inputDir, fname))
		fnames.append(fname)

if len(fnames) < 1: # no files
	raise Exception("No image files found in %s" % inputDir)

fnames = sorted(fnames) # so correct images are matched up
print "Found", str(len(fnames)),"usable files"

# fill the channel arrays
for fname in fnames:
	if C1name in fname:
		C1.append(os.path.join(inputDir, fname))
		#print "Adding C1 image", fname
	elif C2name in fname:
		C2.append(os.path.join(inputDir, fname))
		#print "Adding C2 image", fname
	elif C3name in fname:
		C3.append(os.path.join(inputDir, fname))
		#print "Adding C3 image", fname

print (str(len(C1)), str(len(C2)), str(len(C3)))
if ((len(C1) != len(C3)) or (len(C1) != len(C2)) or (len(C2) != len(C3))):
	raise Exception("Unequal number of channel images found")

IJ.log("Found " + str(len(C1)) + " image sets")

# Loop over the images
for i in range(0, len(C1)):
	IJ.log("Processing set " + str(i))
	
	imp1 = IJ.openImage(os.path.join(inputDir,C1[i])) #image plus
	imp2 = IJ.openImage(os.path.join(inputDir,C2[i]))
	imp3 = IJ.openImage(os.path.join(inputDir,C3[i]))
	
	#stk1 = imp1.getStack() # get the stack within the ImagePlus
	#stk2 = imp2.getStack()
	#stk3 = imp3.getStack()
	
	ip1 = imp1.getProcessor()
	ip1.setMinAndMax(0.0, 65535.0)
	#imp1.updateAndDraw()
	
	ip2 = imp2.getProcessor()
	ip2.setMinAndMax(0.0, 65535.0)
	#imp2.updateAndDraw()
	
	ip3 = imp3.getProcessor()
	ip3.setMinAndMax(0.0, 65535.0)
	#imp3.updateAndDraw()
	
	C1file = os.path.basename(C1[i])
	print "File basename is", C1file
	C2file = os.path.basename(C2[i])
	C3file = os.path.basename(C3[i])
	
	# --- method 1 to merge channels: requires no windows to be shown
	# benchmark 1.9 s
	impMerge = RGBStackMerge.mergeChannels([imp1, imp2, imp3], False)
	ImageConverter(impMerge).convertToRGB()
	# generate a new image without showing, by pulling the ImageProcessor from the new RGB
	copy_ip = impMerge.getProcessor().duplicate()  
	impRGB = ImagePlus(C1file, copy_ip)  
  
	# --- method 2 to merge channels -- requires show() for the merged only
	# benchmark 3.5 s
	
	#impMerge = RGBStackMerge.mergeChannels([imp1, imp2, imp3], False)
	#impMerge.show()
	#impRGB = RGBStackConverter.convertToRGB(impMerge)
	
	# --- method 3 to merge channels -- requires show() for all
	# benchmark 5.2 s
	
	#imp1.show() # required
	#imp2.show()
	#imp3.show()
	
	# use brackets to prevent spaces in filename from causing problems
	#impMerge =IJ.run("Merge Channels...", "c1=[" + C1file + "] c2=[" + C2file + "] c3=[" + C3file + "] create")
	#impRGB = IJ.run(impMerge,'RGB Color','')

	
	# --- edit this section to parse filenames ----
	
	well = C1file.split("_")[0] # part up to the first underscore
	print "Well is", well
	
	if "Stitched[ZProj" in C1file:
		
		# there's no xy or z position; only well
		# projected stitched model: A1_-1_1_1_Stitched[ZProj[Red]]_001.tif
			
		outputName = string.join((well, "_Stitched_ZProj_merge", image_extension), "")
		print "Output name for", C1file, "is", outputName
		IJ.saveAs(impRGB, "Tiff", os.path.join(outputDir, outputName))
	
	elif "ZProj" in C1file:
		
		# it's projected but not stitched; has XY pos but not Z
		# projected model: A1ROI1_-2_3_63_ZProj[Read 2-Blue]_001.tif or A1_-2_3_99_ZProj[Blue]_001.tif

		xy = C1file.split("_")[3]
		print "XY position is",xy
		outputName = string.join((well, "_XY",xy, "_ZProj_merge", image_extension), "")
		print "Output name is", outputName
		IJ.saveAs(impRGB, "Tiff", os.path.join(outputDir, outputName))
		
	else:
		
		# assume it's a raw image
		# raw single image model: A1_01_1_100Z0_Red_001.tif
		# location, step, channel number, XY [no underscore] Z, channel name, timepoint
	
		xyz = C1file.split("_")[3] 
		print "XYZ portion is", xyz
		
		xy = xyz.split("Z")[0]
		print "XY position is",xy
		
		z = xyz.split("Z")[1]
		print "Z position is",z
		
		outputName = string.join((well, "_XY",xy, "_Z", z, "_merge", image_extension), "")
		print "Output name is", outputName
		IJ.saveAs(impRGB, "Tiff", os.path.join(outputDir, outputName))

	# clean up
	
	image_ids = WindowManager.getIDList()

	if image_ids:
		for img_id in image_ids:
			imp = WindowManager.getImage(img_id)
			# Optional: Mark as saved to prevent "Save changes?" popups
			imp.changes = False 
			imp.close()
        
	#impMerge.flush()
	#impMerge.close()
	#	impMerge = None
	#	imp1.close()
	#	imp1 = None
	#	imp2.close()
	#	imp2 = None
	#	imp3.close()
	#	imp3 = None

#  Record end time
end_time = System.nanoTime()

#  Calculate duration
elapsed_time = end_time - start_time
elapsed_seconds = elapsed_time / 1000000000.0

IJ.log("Finished in: " + str(elapsed_seconds) + " seconds")


