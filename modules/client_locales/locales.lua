dofile 'neededtranslations'

-- private variables
local installedLocales
local currentLocale
local missingTranslations = {}

-- public functions
function init()
  installedLocales = {}

  installLocales('/locales')

  -- Force Portuguese regardless of previously saved settings
  if installedLocales['pt'] then
    setLocale('pt')
  elseif installedLocales['br'] then
    setLocale('br')
  else
    pwarning('Portuguese locale not found. Ensure data/locales/pt.lua or data/locales/br.lua exists.')
  end
end

function terminate()
  installedLocales = nil
  currentLocale = nil
end

function generateNewTranslationTable(localename)
  local locale = installedLocales[localename]
  for _i,k in pairs(neededTranslations) do
    local trans = locale.translation[k]
    k = k:gsub('\n','\\n')
    k = k:gsub('\t','\\t')
    k = k:gsub('\"','\\"')
    if trans then
      trans = trans:gsub('\n','\\n')
      trans = trans:gsub('\t','\\t')
      trans = trans:gsub('\"','\\"')
    end
    if not trans then
      print('    ["' .. k .. '"]' .. ' = false,')
    else
      print('    ["' .. k .. '"]' .. ' = "' .. trans .. '",')
    end
  end
end

function installLocale(locale)
  if not locale or not locale.name then
    error('Unable to install locale.')
  end

  local installedLocale = installedLocales[locale.name]
  if installedLocale then
    for word,translation in pairs(locale.translation) do
      installedLocale.translation[word] = translation
    end
  else
    installedLocales[locale.name] = locale
  end
end

function installLocales(directory)
  dofiles(directory)
end

function setLocale(name)
  local locale = installedLocales[name]
  if locale == currentLocale then return end
  if not locale then
    pwarning('Locale ' .. name .. ' does not exist.')
    return false
  end
  currentLocale = locale
  -- Always overwrite saved setting to Portuguese
  g_settings.set('locale', name)
  if onLocaleChanged then onLocaleChanged(name) end
  return true
end

function getInstalledLocales()
  return installedLocales
end

function getCurrentLocale()
  return currentLocale
end

-- global function used to translate texts
function _G.tr(text, ...)
  if currentLocale then
    if tonumber(text) and currentLocale.formatNumbers then
      local number = tostring(text):split('.')
      local out = ''
      local reverseNumber = number[1]:reverse()
      for i=1,#reverseNumber do
        out = out .. reverseNumber:sub(i, i)
        if i % 3 == 0 and i ~= #number then
          out = out .. currentLocale.thousandsSeperator
        end
      end

      if number[2] then
        out = number[2] .. currentLocale.decimalSeperator .. out
      end
      return out:reverse()
    elseif tostring(text) then
      local translation = currentLocale.translation[text]
      if not translation then
        if translation == nil then
          if not missingTranslations[text] then
            pdebug('Unable to translate: "' .. text .. '"')
            missingTranslations[text] = true
          end
        end
        translation = text
      end
      return string.format(translation, ...)
    end
  end
  return text
end
