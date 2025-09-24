import { network } from 'hardhat'

const { ethers } = await network.connect({
  network: 'localhost'
})


async function main() {
  const courseManager = await ethers.getContractAt(
    'CourseManager',
    '0xe7f1725E7734CE288F8367e1Bb143E90bb3F0512'
  )

  
  const tx = await courseManager.purchaseCourseWithSignature(
      4,
      1758548620n,
      27,
      '0x660265da6547e019a4684eb024a59f499a42938914d4a15c0b89b56c0565822b',
      '0x59da38b88fbc8f3e57d6559e7b5c4e20c82dc1815d5836f691b3d7f8d59dac88'
    )

  console.log('tx hash:', tx.hash)
}

main().catch((error) => {
  console.error(error)
  process.exitCode = 1
})
