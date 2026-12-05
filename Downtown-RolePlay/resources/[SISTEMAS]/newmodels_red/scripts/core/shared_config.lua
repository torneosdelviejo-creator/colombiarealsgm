-- ....... CONFIGURATION ............................................

-- These default values can be overridden per model.
DEFAULT_AUTO_MODEL_SETTINGS = {
    ["disableAutoFree"] = false,
    ["disableTXDTextureFiltering"] = false,
    ["enableDFFAlphaTransparency"] = false,
    ["loadRawData"] = false,
    ["loadFilesWithBaseModel"] = false,
    ["applyColAfterDff"] = false,
}

-- For downloadFile behavior
DOWNLOAD_FILE_MAX_RETRIES = 3
DOWNLOAD_RETRY_WAIT_DELAY_MS = 1000

-- Retry when mod files live in another resource and are not downloaded yet
FILE_MISSING_MAX_RETRIES = 30
FILE_MISSING_RETRY_DELAY_MS = 1500

-- NandoCrypt file extension
NANDOCRYPT_EXT = ".nandocrypt"
