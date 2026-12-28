# Builds the two C libraries for Windows into packages\*\vendor. `tools\bloodbit.ps1 setup` loads it when there are no ready ones; tools/ready.sh counts this file as their source.
$nriVersion = "v192"
$sdlVersion = "release-3.4.20"

function New-WorkFolder {
    $folder = Join-Path ([IO.Path]::GetTempPath()) ("bloodbit-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
    New-Item -ItemType Directory -Path $folder | Out-Null
    $folder
}

function Build-Nri([switch]$Dlss) {
    $to = "$root\packages\gpu\vendor\nri"
    $work = New-WorkFolder
    git -c advice.detachedHead=false clone -q --depth 1 -b $nriVersion https://github.com/NVIDIA-RTX/NRI.git "$work\src"; Stop-OnFailure "fetching NRI"
    $formats = "$work\src\Source\VK\SwapChainVK.hpp"
    (Get-Content -Raw $formats).Replace("priority = 3;", "priority = 5;").Replace('"AcquireNextImage2KHR");', '"AcquireNextImage2KHR"); if (vkResult == VK_TIMEOUT || vkResult == VK_NOT_READY) return Result::NOT_READY;').Replace("VK_PRESENT_MODE_IMMEDIATE_KHR : (m_Device", "VK_PRESENT_MODE_MAILBOX_KHR : (m_Device") | Set-Content -NoNewline $formats
    $times = "$work\src\Source\Shared\SharedExternal.h"
    (Get-Content -Raw $times).Replace("NRI_TIMEOUT_FENCE 5000u // 5 sec", "NRI_TIMEOUT_FENCE 100u") | Set-Content -NoNewline $times
    $waits = "$work\src\Source\VK\FenceVK.hpp"
    (Get-Content -Raw $waits).Replace('NRI_RETURN_ON_FAILURE(&m_Device, vkResult == VK_SUCCESS, Result::FAILURE, "WaitSemaphores() timed out!");', 'if (vkResult != VK_SUCCESS) return Result::NOT_READY;') | Set-Content -NoNewline $waits
    $names = "$work\src\Source\VK\ConversionVK.h"
    (Get-Content -Raw $names).Replace("VK_LOGIC_OP_MAX_ENUM, ", "VK_LOGIC_OP_COPY, ") | Set-Content -NoNewline $names
    $ngx = "OFF"
    if ($Dlss) {
        $ngx = "ON"
        $upscaler = "$work\src\Source\Shared\UpscalerInterface.hpp"
        (Get-Content -Raw $upscaler).Replace(" && deviceDesc.tiers.rayTracing)", ")") | Set-Content -NoNewline $upscaler
        Add-Content -Encoding ASCII -Path "$work\src\CMakeLists.txt" -Value @'

# Blood links the static library without CMake's transitive dependencies.
add_custom_command(TARGET NRI_Shared POST_BUILD
    COMMAND "${CMAKE_AR}" /NOLOGO "/OUT:${CMAKE_BINARY_DIR}/combined.lib" "$<TARGET_FILE:NRI_Shared>" "${NGX_LIB}"
    COMMAND "${CMAKE_COMMAND}" -E copy "${CMAKE_BINARY_DIR}/combined.lib" "$<TARGET_FILE:NRI_Shared>"
    COMMAND "${CMAKE_COMMAND}" -E copy "${DLSS_SR_DLL}" "${CMAKE_BINARY_DIR}/nvngx_dlss.dll"
    COMMAND "${CMAKE_COMMAND}" -E copy "${ngx_SOURCE_DIR}/LICENSE.txt" "${CMAKE_BINARY_DIR}/LICENSE-DLSS.txt"
    VERBATIM)
'@
    }
    cmake -S "$work\src" -B "$work\build" "-DNRI_ENABLE_NGX_SDK=$ngx" -DNRI_STATIC_LIBRARY=ON -DNRI_ENABLE_NVTX_SUPPORT=OFF -DNRI_ENABLE_NONE_SUPPORT=OFF -DNRI_ENABLE_WGPU_SUPPORT=OFF -DNRI_ENABLE_D3D11_SUPPORT=OFF -DNRI_ENABLE_D3D12_SUPPORT=OFF; Stop-OnFailure "cmake for NRI"
    cmake --build "$work\build" --config Release --parallel; Stop-OnFailure "building NRI"
    New-Item -ItemType Directory -Force -Path "$to\lib", "$to\include\Extensions" | Out-Null
    Copy-Item "$work\src\Include\*.h" "$to\include"
    Copy-Item "$work\src\Include\Extensions\*.h" "$to\include\Extensions"
    Copy-Item "$work\src\LICENSE.txt" $to
    Get-ChildItem -Recurse -Path "$work\src\_Bin", "$work\build" -Filter "NRI*.lib" | Copy-Item -Destination "$to\lib"
    if ($Dlss) {
        Copy-Item "$work\build\LICENSE-DLSS.txt" $to
        Copy-Item "$work\build\nvngx_dlss.dll" "$to\lib"
        Remove-Item "$root\packages\gpu\vendor\key" -ErrorAction SilentlyContinue
    } else {
        Remove-Item "$to\lib\nvngx_dlss.dll", "$to\LICENSE-DLSS.txt", "$root\dist\nvngx_dlss.dll", "$root\dist\live\*\nvngx_dlss.dll" -ErrorAction SilentlyContinue
    }
}

function Build-Sdl {
    $to = "$root\packages\window\vendor\sdl"
    $work = New-WorkFolder
    git -c advice.detachedHead=false clone -q --depth 1 -b $sdlVersion https://github.com/libsdl-org/SDL.git "$work\src"; Stop-OnFailure "fetching SDL"
    $without = "GPU", "RENDER", "CAMERA", "HAPTIC", "SENSOR", "DIALOG", "OPENGL", "OPENGLES", "VULKAN" | ForEach-Object { "-DSDL_$_=OFF" }
    cmake -S "$work\src" -B "$work\build" -DSDL_SHARED=OFF -DSDL_STATIC=ON -DSDL_TESTS=OFF -DSDL_EXAMPLES=OFF @without; Stop-OnFailure "cmake for SDL"
    cmake --build "$work\build" --config Release --parallel; Stop-OnFailure "building SDL"
    New-Item -ItemType Directory -Force -Path "$to\lib", "$to\include\SDL3" | Out-Null
    Copy-Item "$work\src\include\SDL3\*.h" "$to\include\SDL3"
    Copy-Item "$work\src\LICENSE.txt" $to
    Copy-Item "$work\build\Release\SDL3-static.lib" "$to\lib"
}
