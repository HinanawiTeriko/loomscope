const version = process.argv[2].trim()
const match = /^v?(\d+)\.(\d+)\.(\d+)(?:-([^+ ]+))?/.exec(version)
if (!match) throw new Error("Unknown moonc version " + version)
const [, major, minor, patch, pre] = match
if (+major < 1 || (+major === 1 && +minor === 0 && +patch === 0 && pre &&
    !(/^rc\d+$/.test(pre) && Number(pre.slice(2)) >= 3))) {
  throw new Error("Expected moonc >= 1.0.0-rc3, found " + version)
}
console.log(version)
