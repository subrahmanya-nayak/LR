/*
 * YAML Configuration Loading and Management
 * 
 * This class handles loading, merging, and applying YAML tool configurations
 * for the long-read RNA-seq pipeline.
 */

import groovy.yaml.YamlSlurper

class ToolsConfig {
    
    private Map config = [:]
    private Map defaults = [:]
    private String platform = ""
    private String libraryType = ""
    private boolean defaultsLoaded = false
    private String projectDir = ""
    
    /**
     * Constructor - defers loading until projectDir is set
     */
    ToolsConfig() {
        // Defaults will be loaded when first accessed or when projectDir is set
    }
    
    /**
     * Set the project directory (must be called before loading configs)
     */
    void setProjectDir(String dir) {
        this.projectDir = dir
        loadDefaults()
    }
    
    /**
     * Load default configuration from tools_default.yaml
     */
    private void loadDefaults() {
        if (defaultsLoaded) {
            return
        }
        
        if (!projectDir) {
            println "WARN: Project directory not set, skipping default configuration loading"
            defaults = [:]
            config = [:]
            defaultsLoaded = true
            return
        }
        
        def defaultConfigPath = "${projectDir}/conf/tools_default.yaml"
        def configFile = new File(defaultConfigPath)
        if (configFile.exists()) {
            def yaml = new YamlSlurper()
            defaults = yaml.parse(configFile)
            config = deepCopy(defaults)
            println "INFO: Loaded default tool configurations from ${defaultConfigPath}"
        } else {
            println "WARN: Default configuration file not found: ${defaultConfigPath}"
            defaults = [:]
            config = [:]
        }
        defaultsLoaded = true
    }
    
    /**
     * Load user configuration file and merge with defaults
     */
    void loadUserConfig(String configPath) {
        // Ensure defaults are loaded first
        if (!defaultsLoaded) {
            loadDefaults()
        }
        
        if (!configPath || configPath == "null") {
            println "INFO: No user configuration file specified, using defaults"
            return
        }
        
        def configFile = new File(configPath)
        if (!configFile.exists()) {
            println "ERROR: Configuration file not found: ${configPath}"
            throw new FileNotFoundException("Configuration file not found: ${configPath}")
        }
        
        try {
            def yaml = new YamlSlurper()
            def userConfig = yaml.parse(configFile)
            
            // Validate configuration version
            validateConfigVersion(userConfig)
            
            // Merge user config with defaults (user config takes precedence)
            config = mergeConfigurations(defaults, userConfig)
            
            def configName = userConfig.get('config_name', 'custom')
            def configVersion = userConfig.get('config_version', 'unknown')
            println "INFO: Loaded tool configuration '${configName}' (version ${configVersion}) from ${configPath}"
            
        } catch (Exception e) {
            println "ERROR: Error loading configuration file ${configPath}: ${e.message}"
            throw e
        }
    }
    
    /**
     * Set platform and library type for auto-configuration
     */
    void setPlatform(String platform, String libraryType) {
        this.platform = platform.toLowerCase()
        this.libraryType = libraryType.toLowerCase()
        
        // Apply platform-specific auto-configurations
        applyPlatformDefaults()
    }
    
    /**
     * Apply platform-specific default settings
     */
    private void applyPlatformDefaults() {
        if (!config.containsKey('minimap2')) {
            config['minimap2'] = [:]
        }
        
        def minimap2Config = config['minimap2']
        
        // Auto-select minimap2 preset based on platform/library
        if (minimap2Config.get('preset') == 'auto') {
            if (platform == 'ont' && libraryType == 'drna') {
                minimap2Config['preset'] = 'splice'
                minimap2Config['strand_specific'] = true
            } else if (platform == 'ont' && libraryType == 'cdna') {
                minimap2Config['preset'] = 'splice'
            } else if (platform == 'pacbio' && libraryType == 'cdna') {
                minimap2Config['preset'] = 'asm20'
            } else {
                minimap2Config['preset'] = 'splice'  // default fallback
            }
        }
        
        // Auto-select k-mer size
        if (minimap2Config.get('kmer_size') == 'auto') {
            if (platform == 'ont' && libraryType == 'drna') {
                minimap2Config['kmer_size'] = 14
            } else if (platform == 'pacbio') {
                minimap2Config['kmer_size'] = 19
            } else {
                minimap2Config['kmer_size'] = 15  // default
            }
        }
        
        println "INFO: Applied platform-specific defaults for ${platform}/${libraryType}"
    }
    
    /**
     * Get configuration for a specific tool
     */
    Map getToolConfig(String toolName) {
        // Ensure defaults are loaded
        if (!defaultsLoaded) {
            loadDefaults()
        }
        def toolConfig = config.get(toolName, [:])
        return deepCopy(toolConfig)
    }
    
    /**
     * Get a specific parameter for a tool
     */
    Object getToolParameter(String toolName, String parameterName, Object defaultValue = null) {
        def toolConfig = getToolConfig(toolName)
        return toolConfig.get(parameterName, defaultValue)
    }
    
    /**
     * Get nested parameter (e.g., flair.align.quality_cutoff)
     */
    Object getNestedParameter(String toolName, String subTool, String parameterName, Object defaultValue = null) {
        def toolConfig = getToolConfig(toolName)
        if (toolConfig.containsKey(subTool)) {
            def subConfig = toolConfig[subTool]
            return subConfig.get(parameterName, defaultValue)
        }
        return defaultValue
    }
    
    /**
     * Build command line arguments for a tool based on configuration
     */
    String buildCommandArgs(String toolName, Map parameterMappings) {
        def toolConfig = getToolConfig(toolName)
        def args = []
        
        parameterMappings.each { configKey, cmdFlag ->
            def value = toolConfig.get(configKey)
            if (value != null && value != false) {
                if (value == true) {
                    args.add(cmdFlag)
                } else {
                    args.add("${cmdFlag} ${value}")
                }
            }
        }
        
        return args.join(' ')
    }
    
    /**
     * Validate configuration version compatibility
     */
    private void validateConfigVersion(Map config) {
        def configVersion = config.get('config_version')
        if (!configVersion) {
            println "WARN: No config_version specified in configuration file. Assuming compatibility."
            return
        }
        
        // Parse semantic version (major.minor.patch)
        def versionParts = configVersion.toString().tokenize('.')
        if (versionParts.size() < 2) {
            println "WARN: Invalid version format: ${configVersion}. Expected format: major.minor.patch"
            return
        }
        
        def majorVersion = versionParts[0] as Integer
        def supportedMajorVersion = 1
        
        if (majorVersion != supportedMajorVersion) {
            throw new IllegalArgumentException(
                "Incompatible configuration version ${configVersion}. " +
                "This pipeline supports version ${supportedMajorVersion}.x.x"
            )
        }
        
        println "INFO: Configuration version ${configVersion} is compatible"
    }
    
    /**
     * Validate configuration parameters
     */
    List validateConfiguration() {
        List errors = []
        
        // Add validation logic here
        // Check parameter types, ranges, etc.
        
        return errors
    }
    
    /**
     * Deep merge two configuration maps (user config overrides defaults)
     */
    private Map mergeConfigurations(Map defaults, Map userConfig) {
        Map result = deepCopy(defaults)
        
        userConfig.each { key, value ->
            if (value instanceof Map && result.containsKey(key) && result[key] instanceof Map) {
                result[key] = mergeConfigurations(result[key], value)
            } else {
                result[key] = deepCopy(value)
            }
        }
        
        return result
    }
    
    /**
     * Deep copy of configuration object
     */
    private Object deepCopy(Object obj) {
        if (obj instanceof Map) {
            Map copy = [:]
            obj.each { key, value ->
                copy[key] = deepCopy(value)
            }
            return copy
        } else if (obj instanceof List) {
            return obj.collect { deepCopy(it) }
        } else {
            return obj
        }
    }
    
    /**
     * Get current configuration as a formatted string for logging
     */
    String getConfigSummary() {
        return config.toString()
    }
}