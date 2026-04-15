-- Capacitive Soil Moisture Sensor v1.2
-- Wiring: VCC=3.3V, GND=GND, AOUT=pin 13
--
-- Typical calibration values for v1.2 at 3.3V:
-- DRY_AIR  ~3400 (sensor in open air)
-- WET      ~800  (sensor fully submerged in water)
-- Adjust these two constants if readings seem off.

local SENSOR_PIN = 13
local DRY        = 2634   -- ADC value in dry air = 0%
local WET        = 800    -- ADC value in water   = 100%

local BLACK = display.color565(0,   0,   0)
local WHITE = display.color565(255, 255, 255)
local CYAN  = display.color565(0,   220, 220)
local GRAY  = display.color565(140, 140, 140)

-- Smoothing: average of last SMOOTH_N readings
local SMOOTH_N = 8
local samples  = {}

local raw      = 0    -- latest raw ADC value
local moisture = 0    -- smoothed moisture percent (0-100)

local function read_moisture()
    local value = gpio.analog_read(SENSOR_PIN)

    -- Add to smoothing buffer
    table.insert(samples, value)
    if #samples > SMOOTH_N then table.remove(samples, 1) end

    -- Average the buffer
    local sum = 0
    for _, v in ipairs(samples) do sum = sum + v end
    local avg = sum / #samples

    raw = math.floor(avg)

    -- Map ADC value to 0-100%
    -- Sensor is inverted: lower ADC = more moisture
    local pct = (DRY - avg) * 100 / (DRY - WET)
    if pct < 0   then pct = 0   end
    if pct > 100 then pct = 100 end

    moisture = math.floor(pct)
end

local function draw_bar(pct)
    local W = display.width
    local bar = pct * (W - 20) / 100
    display.fill_rect(10, 170, bar, 14, CYAN)
    display.draw_rect(10, 170, W - 20, 14, GRAY)
end

function lilka.init()
    gpio.set_mode(SENSOR_PIN, gpio.INPUT)
end

function lilka.update(delta)
    if controller.get_state().b.just_pressed then util.exit() end
    read_moisture()
end

function lilka.draw()
    local W = display.width
    local H = display.height
    display.fill_screen(BLACK)

    -- Title
    display.set_font("9x15")
    display.set_text_color(WHITE)
    display.set_cursor(10, 24)
    display.print("Soil moisture")

    -- Large percent value
    display.set_font("10x20")
    display.set_text_size(3)
    display.set_text_color(CYAN)
    display.set_cursor(10, 100)
    display.print(moisture .. " %")
    display.set_text_size(1)

    -- Raw ADC value
    display.set_font("6x13")
    display.set_text_color(GRAY)
    display.set_cursor(10, 148)
    display.print("ADC: " .. raw)

    -- Bar
    draw_bar(moisture)

    -- Exit hint
    display.set_font("9x15")
    display.set_text_color(WHITE)
    display.set_cursor(W // 2, H - 20)
    display.print("B - exit")
end
