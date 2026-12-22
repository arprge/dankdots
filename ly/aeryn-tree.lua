-- AerynOS Serene Tree & Mossy Boulder — High-res half-block (▀) pixel art + live stars & falling leaves
-- Background synced to your Dux/matugen warm espresso-rust (#1c1917) & milky sand (#d6c3b7).

local FPS_COUNT = 15
local FRAME_US = (1 / FPS_COUNT) * 1000000
local SPACE = 0x20
local HALF_TOP = 0x2580 -- ▀ (fg = upper pixel, bg = lower pixel)

local C_BG          = 0x001C1917
local C_STAR_DIM    = 0x00574940
local C_STAR_MID    = 0x009C8A7D
local C_STAR_BRIGHT = 0x00D6C3B7
local LEAF_COLS     = { 0x00D47B46, 0x00D6C3B7, 0x007FA06D, 0x00E0A058, 0x008EB07A }

local IMG_W, IMG_H = 160, 90
local PAL = {
    [string.byte("0")] = 0x00593425,
    [string.byte("1")] = 0x00AB6B3C,
    [string.byte("2")] = 0x00895834,
    [string.byte("3")] = 0x00926538,
    [string.byte("4")] = 0x008E6E4D,
    [string.byte("5")] = 0x0075894D,
    [string.byte("6")] = 0x00657A45,
    [string.byte("7")] = 0x005C7043,
    [string.byte("8")] = 0x00465833,
    [string.byte("9")] = 0x004E6537,
    [string.byte("A")] = 0x00879453,
    [string.byte("B")] = 0x00576838,
    [string.byte("C")] = 0x0038462A,
    [string.byte("D")] = 0x002D3925,
    [string.byte("E")] = 0x003D5432,
    [string.byte("F")] = 0x00473727,
    [string.byte("G")] = 0x00482922,
    [string.byte("H")] = 0x00542D23,
    [string.byte("I")] = 0x00392722,
    [string.byte("J")] = 0x0038231E,
    [string.byte("K")] = 0x00341E1D,
    [string.byte("L")] = 0x00384831,
    [string.byte("M")] = 0x007A432B,
    [string.byte("N")] = 0x00555A35,
    [string.byte("O")] = 0x00343A26,
    [string.byte("P")] = 0x00504A30,
    [string.byte("Q")] = 0x00454A2A,
    [string.byte("R")] = 0x006B6D36,
    [string.byte("S")] = 0x0026261C,
    [string.byte("T")] = 0x00706E4C,
    [string.byte("U")] = 0x00100F0E,
    [string.byte("V")] = 0x006C512F,
    [string.byte("W")] = 0x00CA8B55,
    [string.byte("X")] = 0x00A15D39,
    [string.byte("Y")] = 0x00B1754B,
    [string.byte("Z")] = 0x00C2763F,
    [string.byte("a")] = 0x005A622E,
    [string.byte("b")] = 0x00C57C47,
    [string.byte("c")] = 0x00673827,
    [string.byte("d")] = 0x0035321F,
    [string.byte("e")] = 0x004A542B,
    [string.byte("f")] = 0x00975735,
    [string.byte("g")] = 0x0041251F,
    [string.byte("h")] = 0x00272827,
    [string.byte("i")] = 0x008B4E31,
    [string.byte("j")] = 0x00743D28,
    [string.byte("k")] = 0x00A5925B,
    [string.byte("l")] = 0x0055592C,
    [string.byte("m")] = 0x009A7359,
    [string.byte("n")] = 0x0086482D,
    [string.byte("o")] = 0x004C4F50,
    [string.byte("p")] = 0x0063605B,
    [string.byte("q")] = 0x00443631,
    [string.byte("r")] = 0x0071823C,
    [string.byte("s")] = 0x002D3136,
    [string.byte("t")] = 0x003A3D44,
    [string.byte("u")] = 0x003E4145,
}
local ROWS = {
    "........................................................................001231324555655557889988785AAA6755A56555665668BCDDE89EE889888FGHGIJKDCCCC8888EECDCCELCDD",
    "........................................................................JM111123A5AA5AA657BB77996BB5A7EN55AA56555655668COOC888E9PQ9QQFGGGGICDDECC88CCCEEEEE8ELCD",
    "........................................................................M11113344AAAAAR65666B989E88EPCCO759757A555867BECL8CLC8C8NPF8FGGGGGC88ICEC88EELLEEL88EELD",
    ".......................................................................SFFMM111113AA4ATRT4368NQOFQ8CDIOCCN5B7755676L88CL88EDDODOFNHGGGGGGGIOOKIOIOEEELL8CLELECCC",
    "........................................................................U00113R31AA324A132328NR9QFFFOOIOD8C66676NFPQIOIOCDDDCODCFHHGGGGHGGJJJIIIIOLCE98788CE99EC",
    "...........................................................................VFVW1XY1231311Y3RBR9999E8FGIIOL886688C9FGGGIICLOCECCC0HHGGGGHGGJIIJIKIELEC989979B8LEC",
    "...........................................................................UVVYWZ1121W313W13Ra9B888QFQFGGFOC79588EEFHHGIOEDLCCELQH0HGGHHGGIIJJIFP67ELC797B6BCC8E",
    "...........................................................................0221WWW1ZVV3bXVM3V8N8QOQ88EE8QFGGJPANFFFOGHcHIIOCECDDF00HGG0HGGGIIKN6B665569B76676768",
    "...........................................................................VVV11WW1210VGVUJ33NCPLLLNNBNN8QG000Vc0HHGGGHc0IIOLOODFccHHGc0GGGIFPF6665A56675BB67679",
    "............................................................................UFRWWFYSdSHFJJ23RRRRN8N88NNFFPPPeNPQQFP0ccH0c0IJOE8CF0c0GHccHGIJO7665555566B6B7879CE",
    ".............................................................................U0YY0....JFUJMfRRRRN8NR8PN888988LCCDECCO0cc000GIICCFHc0GHccHGJPNN66559757786B99888C",
    "................................................................................Jd.....UVY22332RRRNRRB3R9LCCEE8QQ8Q8LDOFMMccHGIIGGcc0HccHGgVFB555687599988EECBBC",
    ".......................................................................................F2Wb11333X3RVRRRRB8DDDhQCE8CQLODDC2icc0GIIGHccHccHg0ATABB5BC9886NQB8DDE8O",
    "......................................................................................S333Yb111X333f3VQReQhDD.C8Q8CCDLCCC84fjcHGGHGccH0cHgHHNTPJPNB8CNPN67NBCDIG",
    ".......................................................................................UVWV2WXXZ1Y32VVVS.Q..SSC888CODODCCED4fcc0HHG0c00j0GGGKFBKKP8CDIINB6ONOOIO",
    "........................................................................................VVWYVI122110.RRNQ.....QOC8SDS.PODQCekijc0HHHcc0c0GHGKGJKJDDECGGKNNKKIODD",
    ".........................................................................................W2Y3.SV2FVVUPQO8....OCUSO.SSVP.OeeC7YMccH0Hcccc00GGJIKIJODCFHGIIIIOEDCE",
    "........................................................................................S0UJWSSVMVUS.S.U.....S......SVFQllQCDmfcc00H0ccc00GGJIJJJOCOGGGJIC8QCE8E",
    ".........................................................................................U.....UHS...............JVFJJFV8eeCD8mMj0c00ccc00GGGIJJKOOHHGJhDLECCEEC",
    "..................................................................................................................F23RVVNEECCD4XMcc0cccc0HHGGIIJJIHcHIIDDCDCDCOO",
    "...............................................................................................................UU.P2R88QFOOOOGPmjccHcjcc0cHGgIIIGHcHGJIIIOOOOOOC",
    "..............................................................................................................UV23033RQQCQPGOCDTnc0GcjccccHGgJGGGHGGJIODOIOOCCCD",
    "............................................................................................................UdVVW133RRNQFQ0FLCD830cHcjcccc0GGGGGGGGJIDCCDOOLQCQC",
    "............................................................................................................SF3b113NQ8PPNPP8LCC8YMc0cccccccHGgGGGGGJOCFPCCOOCCCD",
    "............................................................................................................SY311138N8VR9PeQQCC7kMc00cccc0c0HGGGGGJIPPPeeCQOOQeC",
    "...............................................................................................................03MV2RRRVNa8NVC8NmMc00jjccHccGGGGGJKPVdOVQCQPQCel",
    "..............................................................................................................2V0G0323VSVeVBRNNe2Mcccjjc0HcHGGGGgJIJQC.SQleQlePO",
    "..............................................................................................................F..SVM2VV.dPaNVBNP4ncjcMjccHcHGGGGJII.Dd..OllllePO",
    "..................................................................................................................dVMVSSV2VVVlRd4fcjcMjccHcHGGGJJI.....SOQOlQOlQ",
    "..................................................................................................................JSJFU.S02VVJFd4YcMcnMccHc0GGGJJG....SDSSDDQdOC",
    "........................................................................................................................I2J00U.UmYcnjnMccHccGGGJJI......SSSSOS..",
    "...............................................................................................................................UmYcnMnMcc00cGIGIII........SD....",
    "...............................................................................................................................UmYcfnnnccc0cHIGJII..............",
    "...............................................................................................................................UkYj4nnMcccHcHGGJGI..............",
    "...............................................................................................................................UTYjfnMMjccGcHGGgGI..............",
    "...............................................................................................................................UoYjnnMMjccHcHGGGGI..............",
    "...............................................................................................................................UoYjinMMMcj00HGGGGJ..............",
    "...............................................................................................................................UoYjiijMMcj00HGGIGJ..............",
    "...............................................................................................................................UPYjiijMMcMcH0GGIGJ..............",
    "...............................................................................................................................UpYjiijMjcMcH0GGIGG..............",
    "...............................................................................................................................UkYjnijMMcMjHcHGJGq..............",
    "...............................................................................................................................UmbjnijMjcncHcHGJGq..............",
    "...............................................................................................................................UmYMnijMjjMc0cHGJGq..............",
    "................................................................................................................................4YjiijMjjMcHc0GJgq..............",
    "................................................................................................................................4fMffjMjMj0H00Gggq..............",
    "................................................................................................................................4iMXfjMjMcHH00GGGq..............",
    "................................................................................................................................minXinnjMcHH0HGGgq..............",
    "...............................................................................................................................hYnnfnnnnMcGGHGGGJq..............",
    "...............................................................................................................................hYiiijnnnMjHGGGgGJqh.............",
    "...............................................................................................................................hYiffjnnnMjHGHGgGJqh.............",
    "...............................................................................................................................hYiffjnnMjcHGGJGGJGh.............",
    "...............................................................................................................................hYifijnnMjcHGGgGGgGh.............",
    "..............................................................................................................................UqYffnMinMcc0GGJGGgGh.............",
    "..............................................................................................................................UNWffjiinMMccHHJGGgGh.............",
    "..............................................................................................................................UoWXfMfinMjjcHGIGGgGh.............",
    "..............................................................................................................................UPWYfnfnMccjcHGGGGJGI.............",
    "..............................................................................................................................UPWXiMfnjjcjj0GgGJJHI.............",
    "..............................................................................................................................U4WfnMinjjjjc0GGGJJHI.............",
    "..............................................................................................................................UmbinMinMccjc0GGGGJGI.............",
    "..............................................................................................................................U4YjnjnnjccMjcHGGGgGq.............",
    "...............................................................................................................................mXjnjinjccnjcHGGHgGq.............",
    "..............................................................................................................................hWijncnnjccMjc0GGHgGqS............",
    ".............................................................................................................................UqYnjMjfnjcHMcccGGHGGFh............",
    ".............................................................................................................................UNYjMjMfnjcHMc0cGGHGgHh............",
    ".............................................................................................................................U4YcMcifnMcHMjccGJ0GgHI............",
    "..............................................................................................................................mfjncfinjcHjjcHGJHHJGG............",
    "............................................................................................................................UOWMMMjXinccGcjcHGJGHGGq............",
    "............................................................................................................................UpYcMcjXnnjcGcjcHGKGHGJG............",
    ".................................................................................U...........................................kfcnHMfnnjcG0MccGJgHGJGI...........",
    "..............................................................................UUSQCOS......................................UqWjnjG2innj0G0njcHJJGHIGI...........",
    ".............................................................................dQRAkAAARQS.U.................................U44cn0HfinMcHg0njc0JKGGGJq...........",
    "..........................................................................UO5AAAAAAA555rBO................................UOWMjjG0XffMcHgHMMc0gKIGGJGI..........",
    "..........................................................................BA5AA5RrA5RrRBRrBQ..............................UkWjj0gc1XijcGJHMMccGKIGHgJG....S.....",
    ".........................................................................RrRr5rR99RRBRrRBB9BNS.......................O...U4WfMcHJM1fijcGJHcjccHJJGGGJII.SS......",
    ".......................................................................UO9L8aR9CLL9RBRRB88CQ98S......................IOS.TWfnj0GGfXinj0GIGcjMc0JKJGGGGIJSSS.....",
    ".......................................................................hpopp8LLopoL8BRR9988QECO......................SCNmWfnj0GI3YinMcHGIG0jMc0GKKJGHGIIIDS.S.S.",
    "...................................................................O...ppppppoopppoLEBBB8E8CDhDS...S............SS.USTmkYfnjHGKcYfinj0GIIGHcjjcGJKIIGGGJIIhDSSS.",
    "..................................................................USQUsooppoooooooooOCCC89EDhhhs..OS...........SSQSPkYXinjcHGJKffinjcHGIIGHcjMcHGKIIIIGHGGIIDDDD",
    "..................................................................S.Q.toooppooooopoosshhDCCDhhssh.OSS....SS..SS.DQRYijMV0PIJIK0XiMMc0GIJIIGHcjjcHJKIIIIGGGGIIIDD",
    "..................................................................SDOLtooooooooooosssssshDDhhhsthDDdS....SDePealNVicH0HPQOIIDIfXnMc0HGJIIJIG00jcHGIDDIDIIIGGGIIO",
    "..................................................................UOQOtooouttttushsssstshhhhhhhssOOSSdeQaaaRRrRVMcHFFPOQeCCDOVXnjcHFGIIDIIIGF0c00HGOOOODDDOOIOIO",
    ".................................................................SOSOLstootootttshshhssshssshhhshClaRRRRRRRRRlPVllRalaaaaeQPMiMccHGOIDOOCCOIIF0000HGODDOCCDDDDDD",
    "..................................................................SOO8LuooootttushhsssssshsssshhhOelaallaRRRRRRRRRrRRRaaalVnjc0HGIIOODOOCCODOOFGHHHHGIOOCODODDDD",
    "................................................................hOCOQeLtoLQLutsssssssstsshhsssshDDDCCQQeellaaalllRRRRRalVMjc00FJJIOCCQQQCCCCCCDOOIGGFGGODDDDODDD",
    "...........................................................SSSOCeleeeeQCL8QLsssssssOOssshhhhDDhDDDCCCCCQeQellPllPllaaaaMcHGFOOCOCCCCelllleeeeeQCCOOOODGGIDDDDDCD",
    ".....................................................SSSSDCelleleQealeeQQQQODDhhhhhODDhhhhDDDDDCCCCQCeeQQPPllaRRRRaeeQ0HIOOCQelaaleelaaaaaleQQeeQQQCCCDDOOODDOCD",
    "..................................................SSDDDDCCeelalalelaRRRaeeeealCCDOCCCCCCODCCCQQQeeeaaaallaallaaaleCCQQQQelllalllleeeelleelleQQCQQQCCCCDCCCCOCODD",
    "...........................................SSSSSDDDDDDDDCCCCQeeleQQeellllelllalellleCCCCQelllaaaaRaaRRRlllleeeeeQQQQCDDCQeleQQQQQQQQQCOCQQOCQQCODODCCCCQQQCOODDD",
    "...................................SSSSSSShDDDDDDDDDDDDDDCDDCQQQQQCCCCCOCQQCQQQeeQCDDDDDQllleCQQQQeeeQCOCCCCCQCCCCCDDCCODCCCQCQQCQCDDCCCCQCCDOCOOOCOOCCODODDDDDD",
    ".............................SSSSSSSSSSSSDDDDDDDDDDDDDDDDDDDDCCCDDDDDDDDDOODDDOCQCODDDDDDDODDDDDDOCDDDDDDDODDDDDODDDCCCCDDDDDDODDOODOCCCOCCOOODDOOODODDDDDDDDDDD",
}
local last_w, last_h = 0, 0
local art_cells = {}
local art_mask = {}
local stars = {}
local falling_leaves = {}

local timer = ly.clock()
local t_sec = 0

local function build_scene(w, h)
    last_w, last_h = w, h
    art_cells = {}
    art_mask = {}
    stars = {}
    falling_leaves = {}

    if w < 20 or h < 10 then return end

    local virt_h = h * 2
    for y = 0, h - 1 do
        local sy1 = math.floor(((y * 2) * IMG_H) / virt_h) + 1
        local sy2 = math.floor(((y * 2 + 1) * IMG_H) / virt_h) + 1
        if sy1 > IMG_H then sy1 = IMG_H end
        if sy2 > IMG_H then sy2 = IMG_H end
        local row1, row2 = ROWS[sy1], ROWS[sy2]
        for x = 0, w - 1 do
            local sx = math.floor((x * IMG_W) / w) + 1
            if sx > IMG_W then sx = IMG_W end
            local c1 = PAL[string.byte(row1, sx)]
            local c2 = PAL[string.byte(row2, sx)]
            if c1 ~= nil or c2 ~= nil then
                local top_c = c1 or C_BG
                local bot_c = c2 or C_BG
                if top_c == bot_c then
                    art_cells[#art_cells + 1] = { x = x, y = y, b = SPACE, fg = 0, bg = top_c }
                else
                    art_cells[#art_cells + 1] = { x = x, y = y, b = HALF_TOP, fg = top_c, bg = bot_c }
                end
                art_mask[y * w + x] = true
            end
        end
    end

    -- Twinkling milky-sand stars ONLY in open sky
    local star_target = math.max(20, math.min(55, math.floor((w * h) / 100)))
    local tries = 0
    while #stars < star_target and tries < star_target * 6 do
        tries = tries + 1
        local sx = math.random(1, w - 2)
        local sy = math.random(1, math.floor(h * 0.88))
        if not art_mask[sy * w + sx] then
            stars[#stars + 1] = {
                x = sx,
                y = sy,
                phase = math.random(0, 628) / 100,
                bright = (#stars % 5 == 0),
            }
        end
    end

    -- Gentle real-time falling leaves drifting leftward from the canopy
    local num_leaves = math.max(8, math.min(14, math.floor(w / 11)))
    for i = 1, num_leaves do
        falling_leaves[#falling_leaves + 1] = {
            x = math.random(math.floor(w * 0.08), math.floor(w * 0.72)),
            y = math.random(1, math.floor(h * 0.88)),
            vx = -0.17 - (i % 4) * 0.03,
            vy = 0.065 + (i % 3) * 0.02,
            phase = i * 0.95,
            col = LEAF_COLS[(i % #LEAF_COLS) + 1],
        }
    end
end

local function step_wind(w, h)
    t_sec = t_sec + (1 / FPS_COUNT)
    local gust = math.sin(t_sec * 0.6) * 0.08
    for i = 1, #falling_leaves do
        local lf = falling_leaves[i]
        lf.x = lf.x + lf.vx - math.abs(gust)
        lf.y = lf.y + lf.vy + math.sin(t_sec * 1.9 + lf.phase) * 0.035
        if lf.x < 1 or lf.y >= h - 1 then
            lf.x = math.random(math.floor(w * 0.48), math.floor(w * 0.86))
            lf.y = math.random(0, math.max(1, math.floor(h * 0.28)))
        end
    end
end

function draw()
    local w, h = ly.width, ly.height
    if w ~= last_w or h ~= last_h then
        build_scene(w, h)
    end

    local now = ly.clock()
    if now >= timer + FRAME_US then
        step_wind(w, h)
        timer = now
    end

    -- 1. Pure monotone warm espresso backdrop (#1c1917)
    ly.putRect(SPACE, 0, C_BG, 0, 0, w, h)

    -- 2. Subtle twinkling milky-sand stars
    for i = 1, #stars do
        local st = stars[i]
        local tw = (math.sin(t_sec * 1.4 + st.phase) + 1) * 0.5
        local fg = C_STAR_DIM
        local ch = string.byte(".")
        if st.bright and tw > 0.72 then
            fg = C_STAR_BRIGHT
            ch = (tw > 0.88) and string.byte("+") or string.byte(".")
        elseif tw > 0.55 then
            fg = C_STAR_MID
        end
        ly.putCell(ch, fg, C_BG, st.x, st.y)
    end

    -- 3. Crisp half-block pixel-art serene tree & mossy boulder
    for i = 1, #art_cells do
        local c = art_cells[i]
        ly.putCell(c.b, c.fg, c.bg, c.x, c.y)
    end

    -- 4. Real-time wind-blown falling leaves
    for i = 1, #falling_leaves do
        local lf = falling_leaves[i]
        local ix, iy = math.floor(lf.x), math.floor(lf.y)
        if ix >= 0 and ix < w and iy >= 0 and iy < h then
            local under_bg = art_mask[iy * w + ix] and lf.col or C_BG
            ly.putCell(HALF_TOP, lf.col, under_bg, ix, iy)
        end
    end
end

