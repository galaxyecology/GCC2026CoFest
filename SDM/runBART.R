output_folder <- getwd()



## Install required packages

## Load required packages
if (!"embarcadero" %in% installed.packages()[,"Package"]) devtools::install_github("cjcarlson/embarcadero")

library("terra")
library("rjson")
library("raster")
library("dplyr")
library("embarcadero")

## Load functions
source(paste(Sys.getenv("SCRIPT_LOCATION"), "runSDM/funcRunSDM.R", sep = "/"))

input <- fromJSON(file=file.path(outputFolder, "input.json"))
print("Inputs: ")
print(input)


presence_background <- read.table(file = input$presence_background, sep = '\t', header = TRUE) 

# Format for bart() function
presence_background <- presence_background |> data.frame()
predictors <- raster::stack(input$predictors)

covars <- names(predictors)
sdm <- bart(y.train = presence_background[,'pa'],
            x.train = presence_background[, covars],
            keeptrees = TRUE) 
maps <- predict(sdm, predictors, quiet=TRUE, quantiles=c(0.025, 0.975))
map <- maps[[1]] #posterior mean
CI <- map[[3]]-map[[2]]  #Credible interval width


output_pred <- file.path(outputFolder, "sdm_pred.tif")
raster::writeRaster(x = map,
                          filename = output_pred,
                          format='COG',
                          options=c("COMPRESS=DEFLATE"),
                          overwrite = TRUE)

output_uncertainty <- file.path(outputFolder, "uncertainty.tif")
raster::writeRaster(x = CI,
                          output_uncertainty,
                          format='COG',
                          options=c("COMPRESS=DEFLATE"),
                          overwrite = TRUE)
 
output <- list("sdm_pred" = output_pred,
  "sdm_uncertainty" =  output_uncertainty
                  ) 

jsonData <- toJSON(output, indent=2)
write(jsonData, file.path(outputFolder,"output.json"))

# --- Outputs handling via output.json ---
library(jsonlite)
outputs_mapping <- list(sdm_pred = "sdm_pred.tiff", sdm_uncertainty = "sdm_uncertainty.tiff")
output_json_path <- file.path(output_folder, "output.json")
if (file.exists(output_json_path)) {
  outputs_from_json <- jsonlite::read_json(output_json_path, simplifyVector = TRUE)
  expected_outputs  <- c("sdm_pred", "sdm_uncertainty")
  missing_outputs   <- setdiff(expected_outputs, names(outputs_from_json))
  if (length(missing_outputs) > 0) {
    stop(paste("The following output_names were not found in output.json:",
               paste(missing_outputs, collapse = ", ")))
  }
  for (output_name in names(outputs_mapping)) {
    if (output_name %in% names(outputs_from_json)) {
      file.rename(outputs_from_json[[output_name]], outputs_mapping[[output_name]])
    }
  }
}
